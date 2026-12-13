(** Strategy profile card CLI: load cells, compute, write [profile.sexp] and
    [card.md] (dev/plans/strategy-profile-card-2026-12-09.md, step 2). *)

open Core
open Strategy_profile

let _parse_cell spec =
  match String.lsplit2 spec ~on:':' with
  | Some (arm, rest) -> (
      match String.lsplit2 rest ~on:':' with
      | Some (seed, prefix) -> Profile_loader.load_cell_exn ~arm ~seed ~prefix
      | None -> failwithf "--cell %s: expected ARM:SEED:PREFIX" spec ())
  | None -> failwithf "--cell %s: expected ARM:SEED:PREFIX" spec ()

(* Aspect G, only with [--monsters]; written to [capture.sexp]. *)
let _capture ~monsters ~min_run_pct ~reference ~no_tickers ~out_dir cells =
  Option.map monsters ~f:(fun path ->
      let default = Profile_capture.default_config in
      let config =
        {
          default with
          min_run_pct = Option.value min_run_pct ~default:default.min_run_pct;
        }
      in
      let episodes =
        Profile_capture.parse_episodes_csv ~min_run_pct:config.min_run_pct
          (In_channel.read_lines path)
      in
      let c =
        Profile_capture_compare.capture config ~reference episodes cells
      in
      let c =
        if no_tickers then Profile_capture_compare.strip_tickers c else c
      in
      Sexp.save_hum
        (Filename.concat out_dir "capture.sexp")
        (Profile_capture_compare.sexp_of_capture c);
      c)

let run ~cells ~data_dir ~index_symbol ~reference ~monsters ~min_run_pct
    ~out_dir ~no_tickers =
  let index = Profile_loader.load_index_exn ~data_dir ~symbol:index_symbol in
  let cells = List.map cells ~f:_parse_cell in
  let profile =
    Profile_compute.profile
      ~bars:(Profile_loader.bars_lookup ~data_dir)
      Profile_compute.default_config ~index ~reference cells
  in
  let profile =
    if no_tickers then Profile_card.strip_tickers profile else profile
  in
  Core_unix.mkdir_p out_dir;
  let capture =
    _capture ~monsters ~min_run_pct ~reference ~no_tickers ~out_dir cells
  in
  Sexp.save_hum
    (Filename.concat out_dir "profile.sexp")
    (Profile_types.sexp_of_profile profile);
  Out_channel.write_all
    (Filename.concat out_dir "card.md")
    ~data:(Profile_card_capture.render ?capture profile)

let command =
  Command.basic ~summary:"Strategy profile card over one or more backtest cells"
    (let%map_open.Command cells =
       flag "--cell"
         (one_or_more_as_list string)
         ~doc:
           "ARM:SEED:PREFIX a cell; PREFIX-equity_curve.csv, -trades.csv, \
            -macro_trend.sexp, -summary.sexp"
     and data_dir =
       flag "--data-dir" (required string) ~doc:"DIR CSV bar store (index bars)"
     and index_symbol =
       flag "--index-symbol"
         (optional_with_default "GSPC.INDX" string)
         ~doc:"SYM benchmark index (default GSPC.INDX)"
     and reference =
       flag "--reference" (optional string)
         ~doc:"ARM pair other arms' seeds against this arm (aspect D)"
     and monsters =
       flag "--monsters" (optional string)
         ~doc:
           "FILE monster_scan breakout CSV; adds aspect G (big-winner capture) \
            and writes capture.sexp"
     and min_run_pct =
       flag "--min-run-pct" (optional float)
         ~doc:"PCT episode threshold on fwd_run_pct (default 100 = doubled)"
     and out_dir =
       flag "--out-dir" (required string)
         ~doc:"DIR write profile.sexp and card.md here"
     and no_tickers =
       flag "--no-tickers" no_arg
         ~doc:" omit per-ticker lists (public-repo mode)"
     in
     fun () ->
       run ~cells ~data_dir ~index_symbol ~reference ~monsters ~min_run_pct
         ~out_dir ~no_tickers)

let () = Command_unix.run command
