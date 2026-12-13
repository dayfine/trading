(** Section G of the card. See .mli. *)

open Core
module Card = Profile_card
module P = Profile_capture
module Cap = Profile_capture_compare

let _some_int x = Some (Float.of_int x)
let _format = Card.format
let _row = Card.row

let _capture_rows =
  let m f (c : P.cell_capture) = f c.metrics in
  [
    _row "episodes caught" Card.Count (fun (c : P.cell_capture) ->
        _some_int c.n_caught);
    _row "G1 catch rate (%)" Card.Ratio (m (fun x -> x.catch_rate_pct));
    _row "G2 held-through rate" Card.Pct (m (fun x -> x.held_through_pct));
    _row "G3 kept share of the run (log, median)" Card.Ratio
      (m (fun x -> x.kept_share));
    _row "G4 pnl from list trades" Card.Pct (m (fun x -> x.pnl_from_list_pct));
    _row "G5 off-list winners" Card.Count
      (m (fun x -> _some_int x.n_off_list_winners));
  ]

let _capture_table (c : Cap.capture) =
  let arms = List.map c.arms ~f:(fun a -> a.arm) in
  let cells_of arm =
    List.filter c.cells ~f:(fun (x : P.cell_capture) -> String.equal x.arm arm)
  in
  Card.arm_table ~arms ~cells_of _capture_rows

let _reading_name r = Sexp.to_string (Cap.sexp_of_reading r)
let _f1 = Option.value_map ~default:"n/a" ~f:(sprintf "%.1f")
let _signed1 = Option.value_map ~default:"n/a" ~f:(sprintf "%+.1f")

(* The vs-reference columns; "-" for the reference arm itself. *)
let _ref_columns (v : Cap.vs_reference option) =
  let str f = Option.value_map v ~default:"-" ~f in
  let ratio f = _format Card.Ratio (Option.bind v ~f) in
  let diff f = Option.bind v ~f:(fun v -> Option.map v.caught_diff ~f) in
  [
    str (fun v -> v.reference);
    str (fun v -> Int.to_string v.n_pairs);
    _signed1 (diff (fun d -> d.mean_diff));
    _format Card.Ratio (Option.join (diff (fun d -> d.t_stat)));
    ratio (fun v -> v.jaccard_vs_ref);
    ratio (fun v -> v.mean_only_arm);
    ratio (fun v -> v.mean_only_ref);
    str (fun v -> _reading_name v.reading);
  ]

let _redraw_line (a : Cap.arm_capture) =
  let columns =
    [
      a.arm;
      Int.to_string a.n_cells;
      _f1 a.mean_caught;
      _f1 a.sd_caught;
      _format Card.Ratio a.mean_catch_rate;
      _format Card.Ratio a.seed_jaccard;
    ]
    @ _ref_columns a.vs_reference
  in
  "| " ^ String.concat ~sep:" | " columns ^ " |"

let _redraw_table (c : Cap.capture) =
  "| arm | seeds | mean caught | caught seed SD | G1 % | seed Jaccard | \
   reference | pairs | mean caught diff | paired t | Jaccard vs ref | only arm \
   | only ref | reading |"
  :: "|---|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|---|"
  :: List.map c.arms ~f:_redraw_line
  |> String.concat ~sep:"\n"

let _episode_item (e : P.episode) =
  sprintf "%s %s (%+.0f%%)" e.symbol (Date.to_string e.breakout) e.run_pct

let _only_line ~who ~other = function
  | [] -> None
  | eps ->
      Some
        (sprintf "- caught by %s only (no %s seed): %s" who other
           (String.concat ~sep:"; " (List.map eps ~f:_episode_item)))

let _only_lines (a : Cap.arm_capture) =
  match a.vs_reference with
  | None -> []
  | Some v ->
      List.filter_opt
        [
          _only_line ~who:a.arm ~other:v.reference v.arm_only_top;
          _only_line ~who:v.reference ~other:a.arm v.ref_only_top;
        ]

let _capture_notes (c : Cap.capture) =
  [
    sprintf
      "Reference set: %d episodes (breakout rows with forward run >= %.0f%%, \
       one per symbol per up-leg). A trade matches an episode when the symbol \
       is equal and its holding period overlaps [breakout, peak]; renamed \
       tickers do not match. The set ignores the strategy's filters, so levels \
       are low by design: compare arms on one list."
      c.n_episodes c.config.min_run_pct;
    sprintf
      "G2: matching trades cover >= %.0f%% of the window's days. G3: summed \
       ln(1 + trade %%) of matching trades over ln(1 + run %%). G5: trades >= \
       %+.0f%% matching no episode."
      (c.config.held_through_share *. 100.0)
      c.config.winner_pct;
    sprintf
      "Reading (not a verdict), over seeds in both arm and reference with d = \
       caught(arm) - caught(reference): Changes_capture when there are >= %d \
       pairs and |mean d| / (SD d / sqrt pairs) >= %.1f (SD 0: any non-zero \
       mean); otherwise Redraw when Jaccard vs reference is no lower than the \
       lower seed Jaccard, else Different_winners. Undetermined below %d \
       pairs."
      c.config.min_pairs c.config.min_t c.config.min_pairs;
  ]

let _capture_section (c : Cap.capture) =
  let lists = List.concat_map c.arms ~f:_only_lines in
  String.concat ~sep:"\n\n"
    ([ _capture_table c; _redraw_table c ] @ _capture_notes c)
  ^ if List.is_empty lists then "" else "\n\n" ^ String.concat ~sep:"\n" lists

let render ?capture p =
  Card.render p
  ^ Option.value_map capture ~default:"" ~f:(fun c ->
      "\n" ^ Card.section "G. Big-winner capture" (_capture_section c))
