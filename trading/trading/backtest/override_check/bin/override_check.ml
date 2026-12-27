open Core

let _base_config =
  Weinstein_strategy.default_config ~universe:[]
    ~index_symbol:Backtest.Runner.primary_index_symbol

(* Parse and conversion failures are reported like an unknown field: all of them
   would stop the run. *)
let _refusal text =
  try
    let overrides = [ Sexp.of_string text ] in
    ignore
      (Backtest.Overlay_validator.apply_overrides _base_config overrides
        : Weinstein_strategy.config);
    None
  with
  | Failure message -> Some message
  | exn -> Some (Exn.to_string_mach exn)

let _report text =
  match _refusal text with
  | None -> true
  | Some message ->
      printf "%s: %s\n" text message;
      false

let () =
  match List.tl_exn (Array.to_list (Sys.get_argv ())) with
  | [] ->
      eprintf "usage: override_check.exe '<override sexp>' ...\n";
      exit 2
  | overrides ->
      let accepted = List.map overrides ~f:_report in
      exit (if List.for_all accepted ~f:Fn.id then 0 else 1)
