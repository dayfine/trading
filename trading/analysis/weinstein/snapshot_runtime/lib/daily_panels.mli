(** Phase C runtime: per-symbol snapshot cache with LRU eviction.

    Phase C of the daily-snapshot streaming pipeline (see
    [dev/plans/daily-snapshot-streaming-2026-04-27.md] §Phasing Phase C).
    {!Daily_panels.t} sits on top of the directory of per-symbol snapshot files
    written by Phase B and exposes per-(symbol, date) reads to the strategy
    runtime, with a bounded in-memory cache that evicts the least-recently-used
    symbol once a configurable byte budget is exceeded.

    {2 Why "per-symbol" and not "per-day"}

    The Phase B writer produces one [<output-dir>/<SYMBOL>.snap] per universe
    symbol — every date for that symbol lives in one file (see
    [snapshot_pipeline/lib/pipeline.mli] and the directory manifest at
    [<output-dir>/manifest.sexp]). Strategy hot reads are "for symbol X, what
    was its snapshot on day D?" or "the last 30 days of X leading up to D". A
    per-symbol file lets a single load satisfy any window of dates for one
    symbol; a per-date file would force [N] file reads to serve a 30-day history
    for one symbol.

    {2 Dual backing: mmap (v2) and decoded (v1 fallback)}

    A cache entry is one of two backings, chosen by {b format-detecting} each
    file's first bytes against the v2 columnar magic
    ([Snapshot_columnar_codec.magic]):

    - {b Mmap (v2)} — a columnar {!Data_panel_snapshot.Snapshot_columnar}
      reader. The file's columns are memory-mapped once at open; each read
      {b slices} the mapped columns over the requested date range. The OCaml
      heap holds only the reader handle (fd + header + the int32 date index +
      column descriptors); the float-column cells live in the OS page cache and
      fault in lazily, so a resident entry is cheap. This is the path the
      snapshot-format-v2 migration (S3/S4) moves the warehouses to.
    - {b Decoded (v1 fallback)} — for files still in the v1 sexp format
      ([Snapshot_format]), the entire file is decoded into a sorted
      [Snapshot.t array] on first access and held until evicted. This is the
      pre-v2 behaviour, preserved bit-for-bit so existing goldens are unaffected
      until the warehouse is regenerated in v2.

    Both backings are transparent to {!read_today} / {!read_history} callers —
    they see the same row-level results. A single cache may hold a mix of v1 and
    v2 files (e.g. during a partial migration).

    {2 Memory budget + open-handle cap}

    Two limits bound resident state, enforced by the same LRU eviction loop:

    - {b Byte budget.} {!create}'s [max_cache_mb] sets the heap-byte ceiling. A
      [Decoded] entry's bytes ≈ [n_rows * (n_fields * 8 + overhead)]; an [Mmap]
      entry's bytes is small (the int32 date array + a fixed per-handle constant
      — the column pages are page-cache resident, not counted). Once inserting a
      new symbol pushes tracked bytes above the cap, the LRU symbol is evicted.
    - {b Open-handle cap.} Each [Mmap] entry holds an open fd.
      {!create_with_handle_cap}'s [max_mmap_handles] ({!create} uses
      {!default_max_mmap_handles}: the [SNAPSHOT_MAX_MMAP_HANDLES] env var, else
      256 — well under a typical 1024 fd ulimit) bounds the number of resident
      [Mmap] readers; the eviction loop closes the LRU reader's fd once the cap
      is exceeded, even if the byte budget alone would admit more. This is the
      "LRU for handle count" the v2 plan calls for. On a v2 warehouse the byte
      budget rarely binds (an [Mmap] entry charges only its date index), so this
      cap is the effective cache size: a run over N symbols with a cap below N
      re-opens and re-maps nearly every file on every pass. Set it to >= N for a
      warehouse whose readers fit the fd ulimit (each holds one fd + one
      whole-file mapping; #2839).

    Evicting an [Mmap] entry {!Data_panel_snapshot.Snapshot_columnar.close}s its
    reader (releasing the fd + unmapping). {!close} closes every resident
    reader.

    {2 Concurrency}

    {!Daily_panels.t} is not thread-safe. The simulator runs single-threaded
    today; Phase D integrates the runtime with the simulator under that
    assumption. Adding a mutex around the cache + LRU list would suffice for
    multi-threaded callers if that ever becomes a need; deferring it is a
    deliberate scope choice. *)

type t
(** Opaque cache handle. Backed by:

    - the directory's manifest (read at {!create} time),
    - the schema the manifest was written under,
    - a byte-budget cap + an open-handle cap, and
    - an internal per-symbol cache that maps symbol → its loaded backing (an
      mmap reader for v2 files, decoded rows for v1), ordered by recency for LRU
      eviction. *)

val max_mmap_handles_env_var : string
(** Name of the env var {!default_max_mmap_handles} reads:
    ["SNAPSHOT_MAX_MMAP_HANDLES"]. Exposed so runners can log the knob next to
    the resolved value. *)

val max_mmap_handles_of_env : string option -> int
(** [max_mmap_handles_of_env raw] parses the open-handle cap from an env value:
    a strictly-positive int (surrounding whitespace tolerated) is returned as
    is; [None], unparseable, zero or negative all fall back to the built-in
    default of 256. Pure — {!default_max_mmap_handles} is this applied to the
    environment. *)

val default_max_mmap_handles : unit -> int
(** [default_max_mmap_handles ()] is {!max_mmap_handles_of_env} applied to
    [SNAPSHOT_MAX_MMAP_HANDLES]; the cap {!create} passes to
    {!create_with_handle_cap}. Read on every {!create} call, not at module load.
*)

val create_with_handle_cap :
  max_mmap_handles:int ->
  snapshot_dir:string ->
  manifest:Snapshot_pipeline.Snapshot_manifest.t ->
  max_cache_mb:int ->
  t Status.status_or
(** [create_with_handle_cap ~max_mmap_handles ~snapshot_dir ~manifest
     ~max_cache_mb] is {!create} with an explicit resident-[Mmap] reader cap
    instead of {!default_max_mmap_handles}. Like [max_cache_mb], the cap must be
    strictly positive (else [Error Invalid_argument]). *)

val create :
  snapshot_dir:string ->
  manifest:Snapshot_pipeline.Snapshot_manifest.t ->
  max_cache_mb:int ->
  t Status.status_or
(** [create ~snapshot_dir ~manifest ~max_cache_mb] builds a cache rooted at
    [snapshot_dir] under the {!default_max_mmap_handles} handle cap (read from
    the environment on each call). The [manifest] indexes per-symbol snapshot
    files (typically obtained via [Snapshot_pipeline.Snapshot_manifest.read]);
    the runtime uses the manifest's [schema] field as the expected schema for
    every file it opens (schema-skew → loud error per {!read_today} /
    {!read_history}).

    [snapshot_dir] is the directory containing the per-symbol [<SYMBOL>.snap]
    files. Each entry's file is resolved against [snapshot_dir] by basename
    ([Snapshot_pipeline.Snapshot_manifest.resolve_path]); the directory recorded
    in the entry's [path] is ignored, so a warehouse copied to another directory
    reads correctly (#3535). A file missing from [snapshot_dir] surfaces on
    first access as [Error Internal] naming the resolved path and the recorded
    one. The directory is not scanned eagerly — files are opened lazily on first
    access for a symbol.

    [max_cache_mb] is the LRU byte cap in megabytes (1 MB = 1,048,576 bytes).
    Must be positive. The smallest sensible value is enough to hold one symbol's
    full file (Phase B writes a few hundred KB per symbol at T=2520 days × 7
    fields × 8 bytes ≈ 140 KB).

    Returns [Error Invalid_argument] when [max_cache_mb <= 0]. *)

val schema : t -> Data_panel_snapshot.Snapshot_schema.t
(** [schema t] returns the schema all files under this cache must conform to.
    Same value as [t]'s manifest's [schema]. *)

val read_today :
  t ->
  symbol:string ->
  date:Core.Date.t ->
  Data_panel_snapshot.Snapshot.t Status.status_or
(** [read_today t ~symbol ~date] returns the snapshot row for [symbol] on
    [date]. Loads the symbol's snapshot file via the LRU cache.

    Errors:
    - [Error NotFound] when [symbol] is not in the manifest
    - [Error NotFound] when [symbol]'s file does not contain a row dated [date]
    - [Error Failed_precondition] when the file's schema-hash differs from the
      manifest's expected schema-hash (loud schema-drift detection per
      [Snapshot_format.read_with_expected_schema])
    - [Error Internal] for filesystem / decode errors *)

val read_history :
  t ->
  symbol:string ->
  from:Core.Date.t ->
  until:Core.Date.t ->
  Data_panel_snapshot.Snapshot.t list Status.status_or
(** [read_history t ~symbol ~from ~until] returns the snapshot rows for [symbol]
    whose date falls in the inclusive range [[from, until]], ordered
    chronologically (oldest first).

    The window may legitimately be empty when no rows fall in the range (e.g.
    [until < from], or pre-IPO dates) — the result is [Ok []], not an error.
    [Error] is reserved for hard failures (unknown symbol, schema skew, decode
    error).

    Errors are the same as {!read_today} except a date with no matching row
    yields [Ok []] rather than [Error NotFound]. *)

val read_column_history :
  t ->
  symbol:string ->
  col:int ->
  from:Core.Date.t ->
  until:Core.Date.t ->
  (Core.Date.t * float) list Status.status_or
(** [read_column_history t ~symbol ~col ~from ~until] is {!read_history}
    narrowed to one column, without building the other fields of each row. [col]
    is a zero-based index into {!schema} ([Snapshot_schema.index_of]). A [col]
    outside the schema is [Error Invalid_argument], even for an empty range;
    otherwise errors are those of {!read_history}. The read counts as a cache
    hit or miss and marks the symbol most recently used, as {!read_history}
    does. *)

val active_through_for : t -> symbol:string -> Core.Date.t option
(** [active_through_for t ~symbol] returns the per-symbol delisting marker
    recorded in the directory manifest's [file_metadata.active_through]. [None]
    when [symbol] is not in the manifest or its [active_through] field is absent
    (still trading / unknown). This is the seam the [Snapshot_callbacks] layer
    reads to populate [Daily_price.active_through] on every reconstituted bar;
    the screener PI filter consumes the propagated value via
    {!Bar_reader.daily_bars_for}. *)

val cache_bytes : t -> int
(** [cache_bytes t] returns the current sum of estimated bytes resident in the
    cache. Useful for tests that assert eviction kicked in. *)

val max_cache_bytes : t -> int
(** [max_cache_bytes t] is the effective byte budget [t] was created under
    ([max_cache_mb * 1_048_576]). Exposed so a runner can log the cap that was
    actually in force next to the occupancy the run reached, rather than
    re-deriving it from the environment — which would be wrong for a cache built
    via {!create_with_handle_cap} by a caller that never read the env. *)

val max_mmap_handles : t -> int
(** [max_mmap_handles t] is the effective resident-[Mmap] reader cap [t] was
    created under. Same rationale as {!max_cache_bytes}. *)

type resident = { entries : int; bytes : int; mmap_open : int }
[@@deriving sexp, equal]
(** Instantaneous residency of the cache — what it holds {i right now}.

    - [entries] — resident symbol entries (both backings).
    - [bytes] — the same figure {!cache_bytes} returns.
    - [mmap_open] — resident [Mmap] backings, i.e. open fds.

    Distinct from {!occupancy}, which is the peak/mean history of these same
    three quantities. Sampled by periodic tracers (the backtest runner's
    [--gc-trace] CSV) to plot occupancy across a run. *)

val resident : t -> resident
(** [resident t] returns the cache's current {!resident} residency. O(1); takes
    no sample and mutates nothing. *)

type occupancy = Daily_panels_occupancy.summary = {
  max_entries : int;
  max_bytes : int;
  max_mmap_open : int;
  avg_entries : float;
  avg_bytes : float;
}
[@@deriving sexp, equal]
(** Peak and mean resident occupancy observed since {!create}. Answers "how big
    did the cache actually get, and did the caps bind?" from a run log rather
    than from [/proc/<pid>] on a live worker (#2839).

    {b Sampling point: once per insert, after limit enforcement.} Inserts — and
    the evictions they trigger — are the only events that change residency, so
    one sample per insert is a complete record of the distinct resident states
    the cache passed through. No sample is taken per {!read_today} /
    {!read_history}: a hit changes nothing but LRU order, and sampling per read
    would weight the means by read frequency rather than by residency (a hot
    resident symbol read 10k times would drown out the signal). Because the
    sample is taken {i after} both caps are re-enforced, the maxima describe
    peak {b resident} occupancy and never a transient over-limit spike.

    - [max_entries] / [max_bytes] / [max_mmap_open] — high-water marks. Under a
      binding handle cap [max_mmap_open] equals that cap (and [max_entries]
      equals it too when every entry is an [Mmap] backing); a value below the
      cap proves the cap never bound. [max_bytes] can exceed the byte budget by
      design — the budget is best-effort and a single oversized entry stays
      resident (see {!create}), so this reports what was really held.
    - [avg_entries] / [avg_bytes] — means over those samples; [0.0] when nothing
      was ever inserted. A mean well below the peak says the peak was a brief
      excursion, not the steady state.

    {!close} does not reset these — they are lifetime figures. It does drop
    residency to zero, so inserts after a {!close} sample from an empty cache.
*)

type stats = {
  hits : int;
  misses : int;
  miss_absent : int;
  evictions : int;
  n_symbols_touched : int;
  n_symbols_absent : int;
  occupancy : occupancy;
}
[@@deriving sexp, equal]
(** Cumulative cache-access counters observed since {!create}.

    - [hits] — reads served from a resident (already-decoded) symbol entry.
    - [misses] — reads no resident entry could serve, so the manifest was
      consulted. {b Meaning unchanged} since the counter was introduced: it
      still counts every non-hit read, including reads of symbols that are not
      in the manifest at all.
    - [miss_absent] — the subset of [misses] whose symbol is
      {b absent from the manifest}. Such a read can never be served from cache,
      so it is charged on every read of that symbol for the whole run, inflating
      [misses] without any file ever being decoded. On a 26y PIT cell the ~551
      universe names missing from the warehouse manifest accounted for millions
      of such "misses" — a permanent negative lookup, not thrash.
      [misses - miss_absent] is the number of reads that actually loaded +
      decoded a file.
    - [evictions] — LRU evictions that actually dropped a resident entry to
      restore the byte budget or the handle cap.
    - [n_symbols_touched] — distinct symbols ever inserted into the cache. The
      denominator of the honest thrash ratio
      [(misses - miss_absent) / n_symbols_touched]: ≈1 means each symbol was
      decoded roughly once (the cache held the working set), whereas a value
      approaching the number of strategy cycles means the cache is thrashing —
      every cycle re-decoding a symbol it just evicted. Using the {i universe}
      size as the denominator understates thrash whenever the universe is larger
      than the set actually touched.
    - [n_symbols_absent] — distinct symbols looked up and found absent from the
      manifest. The warehouse-coverage hole, counted in names.
    - [occupancy] — see {!occupancy}.

    Every field here is observation only: none is read by the load/evict path,
    so a run's cached data, eviction decisions and results are identical whether
    or not the counters are consulted. *)

val cache_stats : t -> stats
(** [cache_stats t] returns the cumulative {!stats} since {!create}. {!close}
    does not reset the counters — they measure lifetime cache behaviour, so a
    caller can read them after the run to diagnose cache thrash. *)

val close : t -> unit
(** [close t] drops every cached symbol, closing every resident mmap reader's fd
    (so no file descriptors leak). After {!close}, [t] is logically empty;
    subsequent {!read_today} / {!read_history} calls will reload from disk on
    demand. The handle is otherwise still usable.

    Provided so callers (notably the simulator in Phase D) can release snapshot
    memory + file descriptors at well-defined points (e.g. between scenarios).
*)
