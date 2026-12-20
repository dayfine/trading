open Core
open Weinstein_snapshot
module Bar_reader = Weinstein_strategy.Bar_reader

module Weekly_snapshot_generator =
  Weinstein_snapshot_gen.Weekly_snapshot_generator

type t = { prior_records_dir : string option; weeks : int }

let param =
  let%map_open.Command prior_records_dir =
    flag "--prior-records-dir"
      (optional Filename_unix.arg_type)
      ~doc:
        "PATH Directory of earlier weekly records (<YYYY-MM-DD>.sexp). When \
         given, the snapshot carries a watchlist of the names those records \
         listed or skipped, followed to this week (issue #3850). weekly.sh \
         stages them from the trading-results checkout"
  and weeks =
    flag "--watchlist-weeks"
      (optional_with_default Watchlist.default_config.weeks int)
      ~doc:"N Earlier weeks the watchlist follows (default: 8)"
  in
  { prior_records_dir; weeks }

(* Every [<YYYY-MM-DD>.sexp] record in [dir]. A record that does not parse is
   reported and skipped: a missing earlier week shortens the watchlist, it does
   not stop the Friday run. *)
let _prior_records dir =
  let is_record name =
    match String.chop_suffix name ~suffix:".sexp" with
    | Some stem ->
        Option.is_some (Option.try_with (fun () -> Date.of_string stem))
    | None -> false
  in
  Sys_unix.ls_dir dir |> List.filter ~f:is_record
  |> List.sort ~compare:String.compare
  |> List.filter_map ~f:(fun name ->
      match Snapshot_reader.read_from_file (Filename.concat dir name) with
      | Ok t -> Some t
      | Error err ->
          eprintf "Skipping prior record %s: %s\n" name (Status.show err);
          None)

let _stage_number : Weinstein_types.stage -> int = function
  | Stage1 _ -> 1
  | Stage2 _ -> 2
  | Stage3 _ -> 3
  | Stage4 _ -> 4

(* The watchlist market view: the generator's own bar reader, and the stage
   the generator's own per-stock analysis classifies today. *)
let _watch_market (inputs : Weekly_snapshot_generator.inputs) : Watchlist.market
    =
  {
    bars_for =
      (fun ~symbol ->
        Bar_reader.daily_bars_for inputs.bar_reader ~symbol ~as_of:inputs.as_of);
    stage_of =
      (fun symbol ->
        Weekly_snapshot_generator.analyze_ticker inputs symbol
        |> Option.map ~f:(fun (a : Stock_analysis.t) ->
            _stage_number a.stage.stage));
  }

let attach inputs flags snapshot =
  match flags.prior_records_dir with
  | None -> snapshot
  | Some dir ->
      let watchlist =
        Watchlist.build ~config:{ weeks = flags.weeks }
          ~market:(_watch_market inputs) ~current:snapshot (_prior_records dir)
      in
      { snapshot with Weekly_snapshot.watchlist }
