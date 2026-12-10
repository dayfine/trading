(** Profile aspects A-F. See .mli. *)

open Core
module T = Profile_types
module S = Profile_stats

type episode_window = { name : string; start_date : Date.t; end_date : Date.t }

type config = {
  episodes : episode_window list;
  remove_top_k : int list;
  n_top_trades : int;
}

let _episode name start_date end_date =
  {
    name;
    start_date = Date.of_string start_date;
    end_date = Date.of_string end_date;
  }

let default_config =
  {
    episodes =
      [
        _episode "2000-02 dot-com" "2000-03-24" "2002-10-09";
        _episode "2007-09 GFC" "2007-10-09" "2009-03-09";
        _episode "2020 COVID" "2020-02-19" "2020-03-23";
        _episode "2022 bear" "2022-01-03" "2022-10-12";
      ];
    remove_top_k = [ 1; 3; 5 ];
    n_top_trades = 5;
  }

(** Aspect C share columns: top-1 and top-5 trades. *)
let _top_share_small = 1

let _top_share_large = 5

(** Aspect C big-winner thresholds, in pnl percent. *)
let _big_win_pct = 100.0

let _monster_win_pct = 400.0

(* ---- A: trade payoff ---- *)

let r_multiple (t : T.trade) =
  match t.entry_stop with
  | None -> None
  | Some stop ->
      let risk = t.quantity *. Float.abs (t.entry_price -. stop) in
      if Float.(risk > 0.0) then Some (t.pnl_dollars /. risk) else None

let _is_winner (t : T.trade) = Float.(t.pnl_dollars > 0.0)
let _mean_of trades ~f = S.mean (List.map trades ~f)

let _win_loss_ratio ~avg_win ~avg_loss =
  match (avg_win, avg_loss) with
  | Some w, Some l when Float.(l < 0.0) -> Some (w /. Float.abs l)
  | _ -> None

let payoff trades : T.payoff =
  let winners, losers = List.partition_tf trades ~f:_is_winner in
  let rs = List.filter_map trades ~f:r_multiple in
  let n = List.length trades in
  let pct (t : T.trade) = t.pnl_percent in
  let days (t : T.trade) = Float.of_int t.days_held in
  let avg_win = _mean_of winners ~f:pct in
  let avg_loss = _mean_of losers ~f:pct in
  {
    n_trades = n;
    n_zero_risk = n - List.length rs;
    win_rate_pct =
      (if n = 0 then None
       else Some (Float.of_int (List.length winners) /. Float.of_int n *. 100.0));
    avg_win_pct = avg_win;
    avg_loss_pct = avg_loss;
    win_loss_ratio = _win_loss_ratio ~avg_win ~avg_loss;
    r_skew = S.skewness rs;
    worst_r = List.min_elt rs ~compare:Float.compare;
    mean_days_winners = _mean_of winners ~f:days;
    mean_days_losers = _mean_of losers ~f:days;
  }

(* ---- B: market convexity ---- *)

let _period_return series ~start_date ~end_date =
  match
    ( S.value_on_or_before series start_date,
      S.value_on_or_before series end_date )
  with
  | Some a, Some b when Float.(a > 0.0) -> Some (((b /. a) -. 1.0) *. 100.0)
  | _ -> None

let _make_episode (w : episode_window) ~start_date ~end_date (s, i) : T.episode
    =
  let clipped =
    not (Date.equal start_date w.start_date && Date.equal end_date w.end_date)
  in
  {
    name = w.name;
    start_date;
    end_date;
    clipped;
    strategy_return_pct = s;
    index_return_pct = i;
  }

let _episode_return ~equity ~index ~first ~last (w : episode_window) =
  let start_date = Date.max w.start_date first in
  let end_date = Date.min w.end_date last in
  let ret series = _period_return series ~start_date ~end_date in
  if Date.( >= ) start_date end_date then None
  else
    Option.both (ret equity) (ret index)
    |> Option.map ~f:(_make_episode w ~start_date ~end_date)

let _episodes config ~equity ~index =
  match (List.hd equity, List.last equity) with
  | Some (first, _), Some (last, _) ->
      List.filter_map config.episodes
        ~f:(_episode_return ~equity ~index ~first ~last)
  | _ -> []

let convexity config ~equity ~index : T.convexity =
  let pairs =
    S.paired_weekly_returns ~strategy:equity ~index
    |> List.map ~f:(fun (_, s, i) -> (s, i))
  in
  {
    n_weeks = List.length pairs;
    gamma = S.quadratic_gamma pairs;
    bucket_asymmetry = S.bucket_asymmetry pairs;
    up_capture = S.capture ~up:true pairs;
    down_capture = S.capture ~up:false pairs;
    beta = S.beta pairs;
    episodes = _episodes config ~equity ~index;
  }

(* ---- C: tail dependence ---- *)

let _sum_pnl trades =
  List.fold trades ~init:0.0 ~f:(fun acc (t : T.trade) -> acc +. t.pnl_dollars)

let _top_trade (t : T.trade) : T.top_trade =
  {
    symbol = t.symbol;
    entry_date = t.entry_date;
    pnl_dollars = t.pnl_dollars;
    pnl_percent = t.pnl_percent;
  }

let _log_without ~end_value removed =
  let rest = end_value -. removed in
  if Float.(rest > 0.0 && end_value > 0.0) then
    Some (Float.log (rest /. end_value))
  else None

let _count_at_least trades pct =
  List.count trades ~f:(fun (t : T.trade) -> Float.(t.pnl_percent >= pct))

let tail config ~end_value trades : T.tail =
  let best =
    List.sort trades ~compare:(fun (a : T.trade) b ->
        Float.compare b.pnl_dollars a.pnl_dollars)
  in
  let top k = _sum_pnl (List.take best k) in
  let total = _sum_pnl trades in
  let share k = if Float.(total > 0.0) then Some (top k /. total) else None in
  {
    total_pnl = total;
    top1_share = share _top_share_small;
    top5_share = share _top_share_large;
    log_end_without_top =
      List.map config.remove_top_k ~f:(fun k ->
          (k, _log_without ~end_value (top k)));
    n_ge_100pct = _count_at_least trades _big_win_pct;
    n_ge_400pct = _count_at_least trades _monster_win_pct;
    top_trades = List.map (List.take best config.n_top_trades) ~f:_top_trade;
  }

(* ---- Cell and arm ---- *)

let _endpoints (cell : T.cell) =
  match (List.hd cell.equity, List.last cell.equity) with
  | Some first, Some last -> (first, last)
  | _ -> failwithf "cell %s/%s: empty equity curve" cell.arm cell.seed ()

let cell_profile ?bars config ~index (cell : T.cell) : T.cell_profile =
  let (start_date, v0), (end_date, v1) = _endpoints cell in
  {
    arm = cell.arm;
    seed = cell.seed;
    start_date;
    end_date;
    log_growth = Float.log (v1 /. v0);
    payoff = payoff cell.trades;
    convexity = convexity config ~equity:cell.equity ~index;
    tail = tail config ~end_value:v1 cell.trades;
    pain = cell.pain;
    deployment =
      Profile_deployment.deployment ?bars ~equity:cell.equity ~macro:cell.macro
        cell.trades;
  }

let _arms (cells : T.cell_profile list) =
  List.map cells ~f:(fun c -> c.arm)
  |> List.stable_dedup ~compare:String.compare

let _diff_vs_ref ~ref_cells (c : T.cell_profile) =
  List.find ref_cells ~f:(fun (r : T.cell_profile) ->
      String.equal r.seed c.seed)
  |> Option.map ~f:(fun (r : T.cell_profile) -> c.log_growth -. r.log_growth)

let _paired_diffs ~ref_cells cells =
  List.filter_map cells ~f:(_diff_vs_ref ~ref_cells)

let _arm_fragility ~reference all arm : T.fragility =
  let mine =
    List.filter all ~f:(fun (c : T.cell_profile) -> String.equal c.arm arm)
  in
  let reference =
    Option.filter reference ~f:(fun r -> not (String.equal r arm))
  in
  let diffs =
    match reference with
    | None -> []
    | Some r ->
        let ref_cells =
          List.filter all ~f:(fun (c : T.cell_profile) -> String.equal c.arm r)
        in
        _paired_diffs ~ref_cells mine
  in
  {
    arm;
    n_cells = List.length mine;
    sd_log_growth = S.sample_sd (List.map mine ~f:(fun c -> c.log_growth));
    reference;
    n_pairs = List.length diffs;
    mean_log_diff = S.mean diffs;
    sd_log_diff = S.sample_sd diffs;
  }

let fragility ~reference cells =
  List.map (_arms cells) ~f:(_arm_fragility ~reference cells)

let profile ?bars config ~index ~reference cells : T.profile =
  let cells = List.map cells ~f:(cell_profile ?bars config ~index) in
  { cells; fragility = fragility ~reference cells }
