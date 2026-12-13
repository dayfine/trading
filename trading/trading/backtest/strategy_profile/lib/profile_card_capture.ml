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
    _row "G1 catch rate" Card.Pct (m (fun x -> x.catch_rate_pct));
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

let _redraw_line (a : Cap.arm_capture) =
  let v = a.vs_reference in
  let get f = Option.bind v ~f in
  sprintf "| %s | %d | %s | %s | %s | %s | %s | %s | %s | %s | %s |" a.arm
    a.n_cells
    (_format Card.Pct a.mean_catch_rate)
    (_format Card.Pct a.sd_catch_rate)
    (_format Card.Ratio a.seed_jaccard)
    (Option.value_map v ~default:"-" ~f:(fun v -> v.reference))
    (Option.value_map v ~default:"-" ~f:(fun v -> Int.to_string v.n_pairs))
    (_format Card.Ratio (get (fun v -> v.jaccard_vs_ref)))
    (_format Card.Ratio (get (fun v -> v.mean_only_arm)))
    (_format Card.Ratio (get (fun v -> v.mean_only_ref)))
    (Option.value_map v ~default:"-" ~f:(fun v -> _reading_name v.reading))

let _redraw_table (c : Cap.capture) =
  "| arm | seeds | mean G1 | G1 seed SD | seed Jaccard | reference | pairs | \
   Jaccard vs ref | only arm | only ref | reading |"
  :: "|---|---:|---:|---:|---:|---|---:|---:|---:|---:|---|"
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
      c.n_episodes c.min_run_pct;
    sprintf
      "G2: matching trades cover >= %.0f%% of the window's days. G3: summed \
       ln(1 + trade %%) of matching trades over ln(1 + run %%). G5: trades >= \
       %+.0f%% matching no episode."
      (c.held_through_share *. 100.0)
      c.winner_pct;
    "Reading (not a verdict): Redraw = mean G1 within one seed SD (the larger \
     of the two arms') and Jaccard vs reference no lower than the lower seed \
     Jaccard; Changes_capture = mean G1 differs by more than one seed SD; \
     Different_winners = G1 within noise but Jaccard below that baseline.";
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
