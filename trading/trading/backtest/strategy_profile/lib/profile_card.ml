(** Markdown card. See .mli. *)

open Core
module T = Profile_types

type fmt = Pct | Ratio | Coef | Count | Log
type 'a row = { label : string; fmt : fmt; get : 'a -> float option }

let _row label fmt get = { label; fmt; get }
let _some_int x = Some (Float.of_int x)
let _pct_of_share = Option.map ~f:(fun s -> s *. 100.0)

let strip_tickers (p : T.profile) : T.profile =
  let strip (c : T.cell_profile) =
    { c with tail = { c.tail with top_trades = [] } }
  in
  { p with cells = List.map p.cells ~f:strip }

let _format fmt = function
  | None -> "n/a"
  | Some x -> (
      match fmt with
      | Pct -> sprintf "%.1f%%" x
      | Ratio -> sprintf "%.2f" x
      | Coef -> sprintf "%.4f" x
      | Count -> sprintf "%.0f" x
      | Log -> sprintf "%+.3f" x)

let _arms (p : T.profile) =
  List.map p.cells ~f:(fun c -> c.arm)
  |> List.stable_dedup ~compare:String.compare

let _cells_of (p : T.profile) arm =
  List.filter p.cells ~f:(fun c -> String.equal c.arm arm)

(* Arms are columns; each value is the median of [row.get] over the arm's cells. *)
let _arm_table ~arms ~cells_of rows =
  let value a row =
    Profile_stats.median (List.filter_map (cells_of a) ~f:row.get)
  in
  let header = "| metric | " ^ String.concat ~sep:" | " arms ^ " |" in
  let rule = "|---|" ^ String.concat (List.map arms ~f:(fun _ -> "---:|")) in
  let line row =
    let values = List.map arms ~f:(fun a -> _format row.fmt (value a row)) in
    "| " ^ row.label ^ " | " ^ String.concat ~sep:" | " values ^ " |"
  in
  String.concat ~sep:"\n" (header :: rule :: List.map rows ~f:line)

let _table p rows = _arm_table ~arms:(_arms p) ~cells_of:(_cells_of p) rows

(* ---- Row sets per aspect ---- *)

let _overview_rows =
  [
    _row "log end value (ln end/start)" Log (fun (c : T.cell_profile) ->
        Some c.log_growth);
    _row "end / start" Ratio (fun (c : T.cell_profile) ->
        Some (Float.exp c.log_growth));
  ]

let _payoff_rows =
  let p f (c : T.cell_profile) = f c.payoff in
  [
    _row "trades" Count (p (fun x -> _some_int x.n_trades));
    _row "win rate" Pct (p (fun x -> x.win_rate_pct));
    _row "avg win" Pct (p (fun x -> x.avg_win_pct));
    _row "avg loss" Pct (p (fun x -> x.avg_loss_pct));
    _row "avg win / avg loss" Ratio (p (fun x -> x.win_loss_ratio));
    _row "skew of R" Ratio (p (fun x -> x.r_skew));
    _row "worst trade (R)" Ratio (p (fun x -> x.worst_r));
    _row "mean days held, winners" Count (p (fun x -> x.mean_days_winners));
    _row "mean days held, losers" Count (p (fun x -> x.mean_days_losers));
    _row "trades without risk (skipped from R)" Count
      (p (fun x -> _some_int x.n_zero_risk));
  ]

let _episode_names (p : T.profile) =
  List.concat_map p.cells ~f:(fun c ->
      List.map c.convexity.episodes ~f:(fun e -> e.name))
  |> List.stable_dedup ~compare:String.compare

let _episode_value name ~f (c : T.cell_profile) =
  List.find c.convexity.episodes ~f:(fun e -> String.equal e.name name)
  |> Option.map ~f

let _rows_for_episode name =
  [
    _row (name ^ ": strategy") Pct
      (_episode_value name ~f:(fun e -> e.strategy_return_pct));
    _row (name ^ ": index") Pct
      (_episode_value name ~f:(fun e -> e.index_return_pct));
  ]

let _episode_rows p = List.concat_map (_episode_names p) ~f:_rows_for_episode

let _convexity_rows p =
  let b f (c : T.cell_profile) = f c.convexity in
  [
    _row "paired weeks" Count (b (fun x -> _some_int x.n_weeks));
    _row "gamma (quadratic coef, pct units)" Coef (b (fun x -> x.gamma));
    _row "bucket asymmetry (Q1+Q5)/(Q2..Q4)" Ratio
      (b (fun x -> x.bucket_asymmetry));
    _row "up capture" Ratio (b (fun x -> x.up_capture));
    _row "down capture" Ratio (b (fun x -> x.down_capture));
    _row "beta" Ratio (b (fun x -> x.beta));
  ]
  @ _episode_rows p

let _removal_row k =
  _row (sprintf "ln(end without top %d / end), upper bound" k) Log
    (fun (c : T.cell_profile) ->
      List.Assoc.find c.tail.log_end_without_top k ~equal:Int.equal
      |> Option.join)

let _tail_rows (p : T.profile) =
  let ks =
    List.concat_map p.cells ~f:(fun c ->
        List.map c.tail.log_end_without_top ~f:fst)
    |> List.dedup_and_sort ~compare:Int.compare
  in
  let t f (c : T.cell_profile) = f c.tail in
  [
    _row "top-1 trade share of pnl" Pct
      (t (fun x -> _pct_of_share x.top1_share));
    _row "top-5 trade share of pnl" Pct
      (t (fun x -> _pct_of_share x.top5_share));
  ]
  @ List.map ks ~f:_removal_row
  @ [
      _row "trades >= +100%" Count (t (fun x -> _some_int x.n_ge_100pct));
      _row "trades >= +400%" Count (t (fun x -> _some_int x.n_ge_400pct));
    ]

let _pain_rows =
  let e f (c : T.cell_profile) = f c.pain in
  [
    _row "max drawdown" Pct (e (fun x -> x.max_drawdown_pct));
    _row "Ulcer index" Ratio (e (fun x -> x.ulcer_index));
    _row "time below prior peak" Pct (e (fun x -> x.time_in_drawdown_pct));
    _row "longest drawdown (days)" Count
      (e (fun x -> x.max_drawdown_duration_days));
  ]

let _state_rows trend =
  let name = Sexp.to_string (T.sexp_of_trend trend) in
  let s f (c : T.cell_profile) =
    List.find c.deployment.by_state ~f:(fun x -> T.equal_trend x.trend trend)
    |> Option.bind ~f
  in
  [
    _row (name ^ ": weeks") Count (s (fun x -> _some_int x.n_weeks));
    _row (name ^ ": chained log return") Log (s (fun x -> Some x.log_return));
    _row
      (name ^ ": % invested (at cost)")
      Pct
      (s (fun x -> x.mean_invested_pct));
    _row
      (name ^ ": % invested (marked)")
      Pct
      (s (fun x -> x.mean_invested_marked_pct));
  ]

let _deployment_rows =
  [
    _row "% invested (at cost)" Pct (fun (c : T.cell_profile) ->
        c.deployment.mean_invested_pct);
    _row "% invested (marked)" Pct (fun (c : T.cell_profile) ->
        c.deployment.mean_invested_marked_pct);
    _row "trades marked at cost (no bars)" Count (fun (c : T.cell_profile) ->
        Option.map c.deployment.mean_invested_marked_pct ~f:(fun _ ->
            Float.of_int c.deployment.n_cost_fallback_trades));
  ]
  @ List.concat_map T.all_trends ~f:_state_rows

(* ---- Sections that are not arm tables ---- *)

let _top_trade_line (c : T.cell_profile) =
  let item (t : T.top_trade) =
    sprintf "%s %s %+.0f (%+.0f%%)" t.symbol
      (Date.to_string t.entry_date)
      t.pnl_dollars t.pnl_percent
  in
  sprintf "- %s/%s: %s" c.arm c.seed
    (String.concat ~sep:"; " (List.map c.tail.top_trades ~f:item))

let _top_trades (p : T.profile) =
  match
    List.filter p.cells ~f:(fun c -> not (List.is_empty c.tail.top_trades))
  with
  | [] -> []
  | cells ->
      "" :: "Top trades by pnl:" :: "" :: List.map cells ~f:_top_trade_line

let _fragility_line (f : T.fragility) =
  let opt = _format Ratio in
  sprintf "| %s | %d | %s | %s | %d | %s | %s |" f.arm f.n_cells
    (opt f.sd_log_growth)
    (Option.value f.reference ~default:"-")
    f.n_pairs
    (_format Log f.mean_log_diff)
    (opt f.sd_log_diff)

let _fragility_table (p : T.profile) =
  "| arm | cells | SD ln(end/start) | reference | pairs | mean log diff | SD \
   log diff |" :: "|---|---:|---:|---|---:|---:|---:|"
  :: List.map p.fragility ~f:_fragility_line
  |> String.concat ~sep:"\n"

let _window (p : T.profile) =
  match p.cells with
  | [] -> "no cells"
  | c :: _ ->
      sprintf
        "Window %s .. %s; %d cell(s); arm columns are medians across seeds."
        (Date.to_string c.start_date)
        (Date.to_string c.end_date)
        (List.length p.cells)

let _tail_section p =
  let note =
    "Removal is arithmetic (no path replay): an upper bound on dependence."
  in
  String.concat ~sep:"\n"
    (_table p (_tail_rows p) :: "" :: note :: _top_trades p)

let _section title body = sprintf "## %s\n\n%s\n" title body

let render (p : T.profile) =
  let section = _section in
  let convexity = _table p (_convexity_rows p) in
  String.concat ~sep:"\n"
    [
      "# Strategy profile card\n";
      _window p ^ "\n";
      _table p _overview_rows ^ "\n";
      section "A. Trade payoff shape" (_table p _payoff_rows);
      section "B. Market convexity (weekly, vs index)" convexity;
      section "C. Tail dependence" (_tail_section p);
      section "D. Path fragility (across seeds)" (_fragility_table p);
      section "E. Pain (from summary.sexp)" (_table p _pain_rows);
      section "F. Deployment by macro state" (_table p _deployment_rows);
    ]

(* ---- Table helpers shared with Profile_card_capture ---- *)

let row = _row
let format = _format
let arm_table = _arm_table
let section = _section
