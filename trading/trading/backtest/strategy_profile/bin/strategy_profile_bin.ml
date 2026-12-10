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

let run ~cells ~data_dir ~index_symbol ~reference ~out_dir ~no_tickers =
  let index = Profile_loader.load_index_exn ~data_dir ~symbol:index_symbol in
  let profile =
    Profile_compute.profile
      ~bars:(Profile_loader.bars_lookup ~data_dir)
      Profile_compute.default_config ~index ~reference
      (List.map cells ~f:_parse_cell)
  in
  let profile =
    if no_tickers then Profile_card.strip_tickers profile else profile
  in
  Core_unix.mkdir_p out_dir;
  Sexp.save_hum
    (Filename.concat out_dir "profile.sexp")
    (Profile_types.sexp_of_profile profile);
  Out_channel.write_all
    (Filename.concat out_dir "card.md")
    ~data:(Profile_card.render profile)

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
     and out_dir =
       flag "--out-dir" (required string)
         ~doc:"DIR write profile.sexp and card.md here"
     and no_tickers =
       flag "--no-tickers" no_arg
         ~doc:" omit the top-trade list (public-repo mode)"
     in
     fun () ->
       run ~cells ~data_dir ~index_symbol ~reference ~out_dir ~no_tickers)

let () = Command_unix.run command
