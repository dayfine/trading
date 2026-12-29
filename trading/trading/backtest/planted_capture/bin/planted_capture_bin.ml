(** Planted-winners counter: one finished run on one generated market
    ([dev/plans/planted-winners-test-2026-12-29.md]). Only writes [--out]. *)

open Core
open Planted_capture

let _run ~market ~planted ~run ~out =
  let lines file = In_channel.read_lines (run ^ file) in
  let sexp file = Sexp.load_sexp (run ^ file) in
  Capture.rows
    ~planted:(Planted_inputs.parse_planted (In_channel.read_lines planted))
    ~holdings:
      (Planted_inputs.parse_trades (lines "trades.csv")
      @ Planted_inputs.parse_open_positions (lines "open_positions.csv"))
    ~tickets:
      (Capture.long_tickets
         (Backtest.Trade_audit.audit_blob_of_sexp (sexp "trade_audit.sexp")))
    ~log:(Backtest.Candidate_log.t_of_sexp (sexp "candidates.sexp"))
    ~macro:
      (Strategy_profile.Profile_loader.parse_macro_sexp
         (sexp "macro_trend.sexp"))
  |> Capture.to_csv ~market
  |> Out_channel.write_lines out

let command =
  Command.basic
    ~summary:"Count the planted winners one backtest caught, kept and missed"
    (let%map_open.Command market =
       flag "--market" (required string) ~doc:"TAG first column of every row"
     and planted =
       flag "--planted" (required string) ~doc:"FILE the market's planted.csv"
     and run =
       flag "--run" (required string)
         ~doc:
           "PREFIX put before trades.csv, open_positions.csv, \
            trade_audit.sexp, candidates.sexp and macro_trend.sexp: 'DIR/' or \
            'DIR/TAG-'"
     and out = flag "--out" (required string) ~doc:"FILE output CSV" in
     fun () -> _run ~market ~planted ~run ~out)

let () = Command_unix.run command
