(** NYSE advance/decline breadth data loader.

    The domain type is {!Macro.ad_bar}: [(date, advancing, declining)] triples
    used by the macro analyzer's breadth indicators. This module is format-
    agnostic at the top level — it returns [Macro.ad_bar list] regardless of
    which upstream source provided the data.

    {1 Sources}

    Source-specific parsers live in nested submodules. The {!load} façade
    composes multiple sources to maximize coverage:

    - {!Unicorn} — historical NYSE breadth from unicorn.us.com. Two CSV files
      ([YYYYMMDD,count] format), coverage 1965-03-01 to 2020-02-10.
    - {!Synthetic} — breadth computed from the Russell 3000 universe. Two CSV
      files ([YYYYMMDD,count] format), coverage ~1973 to present.

    {1 Composition rules}

    {!load} merges Unicorn and Synthetic series: for dates covered by Unicorn,
    Unicorn data is preferred (it is exchange-official). Synthetic fills:
    - the tail, from the first date after Unicorn's last date; and
    - every interior Unicorn hole wider than the gap threshold
      ({!default_max_interior_gap_days} calendar days between consecutive
      Unicorn bars), with the Synthetic bars strictly inside the hole.

    Synthetic bars before Unicorn's first date are not used. The result is
    deduped by date and sorted chronologically. A hole that Synthetic does not
    cover either stays a hole; {!gaps} / {!gaps_in_window} report it.

    {1 Graceful degradation}

    Missing files return [[]] so that callers can treat breadth data as an
    optional macro input (see {!Macro.analyze}'s [~ad_bars] argument). If only
    one source is present, it is returned alone. *)

module Unicorn : sig
  (** Parser for the unicorn.us.com historical NYSE breadth archive.

      Reads two separate CSVs — [nyse_advn.csv] and [nyse_decln.csv] — from
      [data_dir/breadth/], both two-column [YYYYMMDD,count]. Joins on date and
      drops placeholder rows (the upstream maintainer padded the tail of the
      file with [count=0] rows when it stopped updating in Feb 2020).

      Coverage: 1965-03-01 → 2020-02-10. No live updates. *)

  val load : data_dir:string -> Macro.ad_bar list
  (** [load ~data_dir] reads [data_dir/breadth/nyse_advn.csv] and
      [data_dir/breadth/nyse_decln.csv], joins on date, filters placeholders,
      and returns records sorted by date ascending. Missing files return [[]].
      Malformed rows are silently skipped. *)
end

module Synthetic : sig
  (** Parser for synthetic breadth CSVs computed from the stock universe.

      Reads [synthetic_advn.csv] and [synthetic_decln.csv] from
      [data_dir/breadth/], same two-column [YYYYMMDD,count] format as Unicorn.
      Coverage depends on when [compute_synthetic_adl.exe] was last run. *)

  val load : data_dir:string -> Macro.ad_bar list
  (** [load ~data_dir] reads [data_dir/breadth/synthetic_advn.csv] and
      [data_dir/breadth/synthetic_decln.csv], joins on date, and returns records
      sorted by date ascending. Missing files return [[]]. Malformed rows are
      silently skipped. *)
end

(** {1 Gap detection}

    A breadth series with a hole reads to the macro analyzer as a frozen input:
    the cumulative A-D line and the A-D momentum MA stop moving, and the
    indicators keep voting off stale data. Issue #3238: the committed fixture
    once held one 1965 row and then 2017+, so every 26y run had no breadth for
    2000-2016. These helpers make such holes visible. *)

val default_max_interior_gap_days : int
(** Widest Unicorn hole, in calendar days between consecutive bars, that {!load}
    leaves unfilled (7). The longest legitimate NYSE closure in the archive
    (2001-09-10 to 2001-09-17) is exactly 7 days. *)

val gaps :
  Macro.ad_bar list -> max_gap_days:int -> (Core.Date.t * Core.Date.t) list
(** [gaps bars ~max_gap_days] returns every pair [(a, b)] of consecutive bar
    dates in the date-sorted [bars] with [b - a > max_gap_days] calendar days,
    in chronological order. [[]] for fewer than two bars. *)

val gaps_in_window :
  Macro.ad_bar list ->
  start_date:Core.Date.t ->
  end_date:Core.Date.t ->
  max_gap_days:int ->
  (Core.Date.t * Core.Date.t) list
(** [gaps_in_window bars ~start_date ~end_date ~max_gap_days] is {!gaps} over
    the bars dated in [[start_date, end_date]], with [start_date] and [end_date]
    themselves acting as boundary sentinels: a window whose first bar comes more
    than [max_gap_days] after [start_date] reports [(start_date, first_bar)],
    one whose last bar ends early reports [(last_bar, end_date)], and an empty
    series reports [[(start_date, end_date)]] when the window is wider than
    [max_gap_days]. Used at backtest setup to warn when breadth is missing
    inside the run. *)

val gap_warnings :
  Macro.ad_bar list ->
  skip:bool ->
  start_date:Core.Date.t ->
  end_date:Core.Date.t ->
  max_gap_days:int ->
  string list
(** [gap_warnings bars ~skip ~start_date ~end_date ~max_gap_days] formats one
    line per {!gaps_in_window} gap, in order, without a trailing newline:
    [WARNING: AD breadth gap <lo> -> <hi> (<n> calendar days) inside the run
     window; A-D macro indicators are frozen there]. Returns [[]] when [skip] is
    [true] (the caller armed [skip_ad_breadth], a degraded mode announced at
    load). The backtest runner prints these to stderr at setup so a missing
    breadth input is never a silent frozen indicator (issue #3238). *)

(** {1 Splice rescale (issue #3834)}

    Unicorn counts every NYSE issue (~3,000 a day); Synthetic counts the
    740-name universe, of which only ~370 (1998) to ~530 (2019) trade on a given
    day. The composed series therefore changes scale at the join (Unicorn's last
    date, 2020-02) and inside any Unicorn hole Synthetic fills, while the
    macro's cumulative A-D 26-week change and Momentum Index average read
    windows that span the join.

    When {!rescale.enabled} is set, every Synthetic bar the composition keeps is
    multiplied by one factor [k] (advancing and declining each, rounded to the
    nearest int), fitted at load time by {!splice_rescale_factor}.

    {b Why the daily net, not the issue count.} The macro reads only the daily
    net ([advancing - declining]): the cumulative A-D line and the Momentum
    Index are both built from it. A 740-name set of larger, more correlated
    stocks moves together more than the whole NYSE list, so its nets are a
    larger fraction of its issues. Fitting [k] on issues (5.57 over 2018-2020)
    would overscale the nets by ~1.5x against the net ratio (~3.9); [k] is
    therefore the ratio of summed absolute daily nets.
    {b Why at the join, not over the whole overlap.} The two series overlap from
    1998 to 2020 with daily-net correlation 0.89-0.97 every year, but the
    NYSE/Synthetic regression slope falls from 5.7 (1998) to 3.7-3.8 (2018-2019)
    because Synthetic's live-name count grows while NYSE's stays flat. A
    constant fitted on the whole overlap would average the 1998 ratio into a
    2020+ tail it no longer describes; the last [calibration_days] overlapping
    days before the join measure the ratio the tail actually continues from. The
    same [k] is applied to interior-hole fills, where it is an approximation
    (the ratio was larger earlier); the committed NYSE file has no hole wider
    than 7 days. *)

val default_splice_rescale_calibration_days : int
(** Default {!rescale.calibration_days}: [504] overlapping trading days (~2
    years). *)

type rescale = {
  enabled : bool; [@sexp.default false]
      (** Scale the Synthetic fills. Default [false]: bars bit-identical to the
          unscaled composition. *)
  calibration_days : int; [@sexp.default default_splice_rescale_calibration_days]
      (** Number of overlapping trading days, ending at Unicorn's last date,
          over which [k] is fitted. Below [1] no factor is fitted (no scaling).
          A span longer than the overlap uses the whole overlap. *)
}
[@@deriving sexp]
(** The splice-rescale option, carried on the strategy config as
    [ad_splice_rescale]. *)

val no_rescale : rescale
(** [{ enabled = false; calibration_days =
     default_splice_rescale_calibration_days }]. *)

val splice_rescale_factor :
  calibration_days:int ->
  unicorn:Macro.ad_bar list ->
  synthetic:Macro.ad_bar list ->
  float option
(** [splice_rescale_factor ~calibration_days ~unicorn ~synthetic] is
    [k = sum |advancing - declining| of Unicorn / the same sum of Synthetic]
    over the last [calibration_days] dates, on or before Unicorn's last date,
    that both date-sorted series cover. [None] when [calibration_days < 1],
    [unicorn] is empty, or the Synthetic sum over those days is zero (no
    overlap, or every Synthetic day flat). *)

(** {1 Composed loader} *)

val load_with :
  rescale:rescale ->
  max_interior_gap_days:int ->
  data_dir:string ->
  Macro.ad_bar list
(** [load_with ~rescale ~max_interior_gap_days ~data_dir] is {!load} with an
    explicit interior-gap threshold (Synthetic fills any Unicorn hole wider than
    [max_interior_gap_days] calendar days) and the splice-rescale option: with
    [rescale.enabled] every Synthetic bar kept (the tail and the hole fills) is
    scaled by {!splice_rescale_factor}; with it off, or when no factor can be
    fitted, the bars are those of the unscaled composition. Unicorn bars are
    never scaled. The backtest runner and the weekly-picks generator both reach
    it through [Weinstein_strategy.load_ad_bars], which passes the strategy
    config's [ad_splice_rescale]. *)

val load : data_dir:string -> Macro.ad_bar list
(** [load ~data_dir] returns the best available breadth data from the caller's
    data directory: {!load_with} at {!default_max_interior_gap_days} with
    {!no_rescale}. Unicorn is preferred for any date it covers; Synthetic fills
    the tail after Unicorn's last date and every interior Unicorn hole wider
    than the threshold. If only one source is present, it is returned alone.
    Missing files degrade gracefully to [[]]. *)
