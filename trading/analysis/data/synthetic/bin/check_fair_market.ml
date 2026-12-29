(** check_fair_market -- self-check of a generated market.

    {v check_fair_market.exe -market-dir <dir> v}

    Reads the bars back, prints each statistic with its standard error, and
    exits 1 when a gated check fails. A market made with [-trend] is meant to
    fail. See [Synthetic.Fair_market_check]. *)

open Core

let _verdict (r : Synthetic.Fair_market_check.result) =
  match (r.gated, r.passed) with
  | false, _ -> "info"
  | true, true -> "pass"
  | true, false -> "FAIL"

let _print (r : Synthetic.Fair_market_check.result) =
  printf "%-4s  %-38s value %+.6f  se %.6f  z %+.2f\n" (_verdict r) r.name
    r.value r.standard_error r.z

let _check ~z_limit ~market_dir =
  let config = { Synthetic.Fair_market_check.default with z_limit } in
  match Synthetic.Fair_market_store.load ~dir:market_dir with
  | Error status ->
      eprintf "Error: %s\n%!" (Status.show status);
      false
  | Ok market ->
      let results = Synthetic.Fair_market_check.run config market in
      List.iter results ~f:_print;
      Synthetic.Fair_market_check.passed results

let _run ~z_limit ~market_dir =
  let ok = _check ~z_limit ~market_dir in
  print_endline (if ok then "SELF-CHECK PASS" else "SELF-CHECK FAIL");
  if not ok then exit 1

let command =
  Command.basic ~summary:"Check that a generated market holds no trend"
    (let%map_open.Command market_dir =
       flag "market-dir" (required string)
         ~doc:"DIR Directory written by generate_fair_market"
     and z_limit =
       flag "z-limit"
         (optional_with_default Synthetic.Fair_market_check.default.z_limit
            float)
         ~doc:"Z Standard errors allowed (default 3)"
     in
     fun () -> _run ~z_limit ~market_dir)

let () = Command_unix.run command
