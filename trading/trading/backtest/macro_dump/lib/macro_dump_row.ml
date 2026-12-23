open Core

(* (reading name, column slug), in column order. *)
let _columns =
  [
    ("Index Stage", "index_stage");
    ("A-D Line", "ad_line");
    ("Momentum Index", "momentum");
    ("NH-NL", "nh_nl");
    ("Global Markets", "global");
  ]

let indicator_names = List.map _columns ~f:fst

let header =
  let per_indicator =
    List.concat_map _columns ~f:(fun (_, slug) ->
        [ slug ^ "_signal"; slug ^ "_weight"; slug ^ "_detail" ])
  in
  String.concat ~sep:"\t"
    ([ "date"; "trend"; "breadth_state"; "confidence" ] @ per_indicator)

let _signal_string = function
  | `Bullish -> "Bullish"
  | `Bearish -> "Bearish"
  | `Neutral -> "Neutral"

let _one_line s =
  String.map s ~f:(function '\t' | '\n' | '\r' -> ' ' | c -> c)

let _not_available = [ "na"; "na"; "na" ]

let _indicator_cells (indicators : Macro.indicator_reading list) name =
  match
    List.find indicators ~f:(fun (r : Macro.indicator_reading) ->
        String.equal r.name name)
  with
  | None -> _not_available
  | Some r ->
      [ _signal_string r.signal; sprintf "%.2f" r.weight; _one_line r.detail ]

let render ~date (result : Macro.result) =
  let fixed =
    [
      Date.to_string date;
      Sexp.to_string (Weinstein_types.sexp_of_market_trend result.trend);
      Sexp.to_string
        (Weinstein_types.sexp_of_breadth_state result.breadth_state);
      sprintf "%.4f" result.confidence;
    ]
  in
  String.concat ~sep:"\t"
    (fixed
    @ List.concat_map indicator_names ~f:(_indicator_cells result.indicators))
