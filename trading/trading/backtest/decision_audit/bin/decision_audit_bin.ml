(** [decision_audit] — per-screen faithfulness audit of a backtest's entries.

    Reads a [trade_audit.sexp] (produced by {!Backtest.Result_writer.write}
    alongside [trades.csv]), groups the entry decisions by weekly screen date,
    and for each screen compares the {b funded} entries against the
    {b cash-rejected near-misses} on the captured decision-time features (score,
    grade, stage, weeks_advancing, rs_value, volume_ratio, sector).

    This is a read-only faithfulness lens — it changes no strategy behaviour and
    grades no picks by outcome. It answers: at each screen, do the funded names
    differ from the near-misses on any signal we capture? If none, the tie is
    uninformative and selection is faithful; if one does and we are not funding
    on it, that is a candidate lever. See
    [dev/plans/per-screen-decision-audit-2026-06-30.md].

    When [--snapshot-dir] is supplied, the Phase-2 forward-return counterfactual
    section is appended: the honest "usable signal left on the table" test —
    does the forward return of the cash-rejected near-misses differ from the
    funded names? Absent [--snapshot-dir], only the Phase-1 faithfulness report
    is emitted (no bar reads needed).

    The lens has two input modes, exactly one of which must be selected:

    - [--audit <trade_audit.sexp>] — the backtest path (above).
    - [--weekly-picks-dir <dir>] — the {b live} path: every [*.sexp] in [dir] is
      a {!Weekly_snapshot.t} (a per-Friday live screen), adapted into the same
      {!Screen_record.t} shape via {!Decision_audit.Weekly_adapter}. The top
      [--displayed-k] (default 3) long candidates stand in for the "funded"
      entries; everything below the displayed cut (remaining longs + all shorts)
      becomes the near-misses. This runs the identical Phase-1 report (and
      Phase-2 counterfactual, if [--snapshot-dir] is also given) on live picks.

    Usage:
    {[
      decision_audit --audit <trade_audit.sexp> [--out report.md]
        [--snapshot-dir <warehouse>] [--horizon-weeks 12]
      decision_audit --weekly-picks-dir <dir> [--displayed-k 3] [--out report.md]
        [--snapshot-dir <warehouse>] [--horizon-weeks 12]
    ]}

    Exactly one of [--audit] / [--weekly-picks-dir] is required (supplying both
    or neither is an error). [--out], when given, writes the markdown there;
    otherwise it goes to stdout. [--snapshot-dir] points at the snapshot
    warehouse the run was produced against; when given, the counterfactual
    section is computed and appended. [--horizon-weeks] (default 12) is the
    forward horizon the counterfactual measures returns over. [--displayed-k]
    (default 3) is the displayed-cut for the weekly-picks adapter.

    [--lifecycle-csv] / [--lifecycle-summary-csv] write the candidate-lifecycle
    CSVs ({!Decision_audit.Candidate_lifecycle}, #3851). *)

open Core
module TA = Backtest.Trade_audit
module DA = Decision_audit
module Bar_reader = Weinstein_strategy.Bar_reader
module Daily_panels = Snapshot_runtime.Daily_panels
module Snapshot_callbacks = Snapshot_runtime.Snapshot_callbacks
module Snapshot_manifest = Snapshot_pipeline.Snapshot_manifest
module Snapshot_reader = Weinstein_snapshot.Snapshot_reader

(* Default forward horizon (weeks) for the Phase-2 counterfactual — one quarter,
   matching the [decision_grading] grade horizon. *)
let _default_horizon_weeks = 12

(* Default displayed-cut for the weekly-picks adapter: the top-N long candidates
   a human would act on each week stand in for the "funded" entries. *)
let _default_displayed_k = 3

(* Daily_panels LRU cache budget for the forward-bar reads. Each candidate reads
   a handful of weeks, so a modest cap suffices — same value the
   [decision_grading] lens uses. *)
let _cache_mb = 512

let _usage () =
  eprintf
    "Usage: decision_audit (--audit <trade_audit.sexp> | --weekly-picks-dir \
     <dir> [--displayed-k 3]) [--out report.md] [--snapshot-dir <warehouse>] \
     [--horizon-weeks 12] [--lifecycle-csv <path>] [--lifecycle-summary-csv \
     <path>]\n";
  Stdlib.exit 1

type _parse_acc = {
  mutable audit_path : string option;
  mutable weekly_picks_dir : string option;
  mutable displayed_k : int option;
  mutable out_path : string option;
  mutable snapshot_dir : string option;
  mutable horizon_weeks : int option;
  mutable lifecycle_csv : string option;
  mutable lifecycle_summary_csv : string option;
}

(** Parse a required-positive int flag, exiting with a clear message otherwise.
    Shared by [--horizon-weeks] (strictly positive) and [--displayed-k] (which
    additionally admits 0 — funds no longs — via [~min]). *)
let _parse_pos_int ~flag ~min s =
  match Or_error.try_with (fun () -> Int.of_string (String.strip s)) with
  | Ok n when n >= min -> n
  | _ ->
      eprintf "%s requires an int >= %d, got %S\n" flag min s;
      Stdlib.exit 1

let _parse_flag args =
  let acc =
    {
      audit_path = None;
      weekly_picks_dir = None;
      displayed_k = None;
      out_path = None;
      snapshot_dir = None;
      horizon_weeks = None;
      lifecycle_csv = None;
      lifecycle_summary_csv = None;
    }
  in
  let rec loop = function
    | [] -> acc
    | "--audit" :: p :: rest ->
        acc.audit_path <- Some p;
        loop rest
    | "--weekly-picks-dir" :: p :: rest ->
        acc.weekly_picks_dir <- Some p;
        loop rest
    | "--displayed-k" :: s :: rest ->
        acc.displayed_k <- Some (_parse_pos_int ~flag:"--displayed-k" ~min:0 s);
        loop rest
    | "--out" :: p :: rest ->
        acc.out_path <- Some p;
        loop rest
    | "--snapshot-dir" :: p :: rest ->
        acc.snapshot_dir <- Some p;
        loop rest
    | "--lifecycle-csv" :: p :: rest ->
        acc.lifecycle_csv <- Some p;
        loop rest
    | "--lifecycle-summary-csv" :: p :: rest ->
        acc.lifecycle_summary_csv <- Some p;
        loop rest
    | "--horizon-weeks" :: s :: rest ->
        acc.horizon_weeks <-
          Some (_parse_pos_int ~flag:"--horizon-weeks" ~min:1 s);
        loop rest
    | _ -> _usage ()
  in
  loop args

(** Load the audit blob from [path]. Accepts both the combined {!TA.audit_blob}
    envelope and the bare {!TA.audit_records} list (read with no cascade
    summaries), matching the loader in [decision_grading_bin]. *)
let _load_audit_blob ~path : TA.audit_blob =
  let sexp = Sexp.load_sexp path in
  try TA.audit_blob_of_sexp sexp
  with _ ->
    { audit_records = TA.audit_records_of_sexp sexp; cascade_summaries = [] }

(** Read one weekly snapshot from [file], exiting on a parse / schema error so a
    bad file surfaces immediately rather than being silently dropped. *)
let _load_snapshot ~file : Weinstein_snapshot.Weekly_snapshot.t =
  match Snapshot_reader.read_from_file file with
  | Ok snap -> snap
  | Error err ->
      eprintf "decision_audit: cannot read %s: %s\n" file (Status.show err);
      Stdlib.exit 1

(** Load every [*.sexp] under [dir] as a {!Weekly_snapshot.t}. Exits when [dir]
    contains no snapshot files (an empty run is almost always a wrong path). *)
let _load_weekly_snapshots ~dir : Weinstein_snapshot.Weekly_snapshot.t list =
  let files =
    Sys_unix.readdir dir |> Array.to_list
    |> List.filter ~f:(fun f -> String.is_suffix f ~suffix:".sexp")
    |> List.sort ~compare:String.compare
    |> List.map ~f:(Filename.concat dir)
  in
  (match files with
  | [] ->
      eprintf "decision_audit: no *.sexp weekly-picks files under %s\n" dir;
      Stdlib.exit 1
  | _ -> ());
  List.map files ~f:(fun file -> _load_snapshot ~file)

(** Build the {!DA.Screen_record.t} list for whichever input mode was selected.
    Exits with a usage error unless exactly one of [--audit] /
    [--weekly-picks-dir] is supplied. *)
let _screens_of_mode acc : DA.Screen_record.t list =
  match (acc.audit_path, acc.weekly_picks_dir) with
  | Some _, Some _ ->
      eprintf "--audit and --weekly-picks-dir are mutually exclusive\n";
      _usage ()
  | None, None ->
      eprintf "one of --audit / --weekly-picks-dir is required\n";
      _usage ()
  | Some audit_path, None ->
      let records = (_load_audit_blob ~path:audit_path).audit_records in
      let screens = DA.Screen_record.of_audit_records records in
      eprintf "decision_audit: %d entries across %d screens from %s\n%!"
        (List.length records) (List.length screens) audit_path;
      screens
  | None, Some dir ->
      let snaps = _load_weekly_snapshots ~dir in
      let displayed_k =
        Option.value acc.displayed_k ~default:_default_displayed_k
      in
      let screens = DA.Weekly_adapter.of_weekly_snapshots snaps ~displayed_k in
      eprintf
        "decision_audit: %d weekly snapshots -> %d screens (displayed_k=%d) \
         from %s\n\
         %!"
        (List.length snaps) (List.length screens) displayed_k dir;
      screens

(** Build a snapshot-backed {!Bar_reader.t} over [snapshot_dir]. Exits the
    process on a missing/corrupt manifest or panel-open failure (the "warehouse
    not built" failure mode surfaces immediately). Mirrors
    [decision_grading_bin._bar_reader_of_snapshot]. *)
let _bar_reader_of_snapshot ~snapshot_dir =
  let manifest_path = Filename.concat snapshot_dir "manifest.sexp" in
  let manifest =
    match Snapshot_manifest.read ~path:manifest_path with
    | Ok m -> m
    | Error err ->
        eprintf "decision_audit: cannot read %s: %s\n" manifest_path
          (Status.show err);
        Stdlib.exit 1
  in
  let panels =
    match
      Daily_panels.create ~snapshot_dir ~manifest ~max_cache_mb:_cache_mb
    with
    | Ok p -> p
    | Error err ->
        eprintf "decision_audit: Daily_panels.create failed: %s\n"
          (Status.show err);
        Stdlib.exit 1
  in
  Bar_reader.of_snapshot_views (Snapshot_callbacks.of_daily_panels panels)

(** The Phase-2 counterfactual section, or the empty string when no
    [--snapshot-dir] was supplied (Phase-1 only). *)
let _counterfactual_section ~snapshot_dir ~horizon_weeks screens : string =
  match snapshot_dir with
  | None -> ""
  | Some dir ->
      let bar_reader = _bar_reader_of_snapshot ~snapshot_dir:dir in
      let forwards =
        DA.Counterfactual.compute screens ~bar_reader ~horizon_weeks
      in
      eprintf
        "decision_audit: forward-return counterfactual over %dw for %d \
         candidates\n\
         %!"
        horizon_weeks (List.length forwards);
      "\n" ^ DA.Report.counterfactual_to_markdown forwards

(* Forward horizons (weeks) of the candidate-lifecycle CSVs (#3851). *)
let _lifecycle_horizons_weeks = [ 4; 8; 12 ]

(** Write the candidate-lifecycle CSVs ([--lifecycle-csv] rows and/or
    [--lifecycle-summary-csv] side x skip-reason summary); both need [--audit]
    and [--snapshot-dir]. *)
let _lifecycle_step acc =
  let module LR = DA.Candidate_lifecycle_report in
  let horizons_weeks = _lifecycle_horizons_weeks in
  match (acc.lifecycle_csv, acc.lifecycle_summary_csv) with
  | None, None -> ()
  | rows_path, summary_path -> (
      match (acc.audit_path, acc.snapshot_dir) with
      | Some path, Some snapshot_dir ->
          let rows =
            DA.Candidate_lifecycle.of_audit_blob (_load_audit_blob ~path)
              ~bar_reader:(_bar_reader_of_snapshot ~snapshot_dir)
              ~horizons_weeks
          in
          eprintf "decision_audit: %d lifecycle episodes\n%!" (List.length rows);
          Option.iter rows_path ~f:(fun p ->
              Out_channel.write_all p
                ~data:(LR.rows_to_csv ~horizons_weeks rows));
          Option.iter summary_path ~f:(fun p ->
              Out_channel.write_all p
                ~data:(LR.summary_to_csv ~horizons_weeks (LR.summarize rows)))
      | _ ->
          eprintf "--lifecycle-*-csv need --audit and --snapshot-dir\n";
          _usage ())

let () =
  let acc = _parse_flag (List.tl_exn (Array.to_list (Sys.get_argv ()))) in
  let horizon_weeks =
    Option.value acc.horizon_weeks ~default:_default_horizon_weeks
  in
  let screens = _screens_of_mode acc in
  _lifecycle_step acc;
  let markdown =
    DA.Report.to_markdown screens
    ^ _counterfactual_section ~snapshot_dir:acc.snapshot_dir ~horizon_weeks
        screens
  in
  match acc.out_path with
  | Some path ->
      Out_channel.write_all path ~data:markdown;
      eprintf "decision_audit: wrote %s\n%!" path
  | None -> print_string markdown
