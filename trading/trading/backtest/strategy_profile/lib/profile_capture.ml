(** Big-winner capture (aspect G). See .mli. *)

open Core
module T = Profile_types
module S = Profile_stats

type episode = {
  symbol : string;
  breakout : Date.t;
  peak : Date.t;
  run_pct : float;
}
[@@deriving sexp, compare, equal]

type config = {
  min_run_pct : float;
  held_through_share : float;
  winner_pct : float;
  n_listed : int;
  min_pairs : int;
  min_t : float;
}
[@@deriving sexp]

let default_config =
  {
    min_run_pct = 100.0;
    held_through_share = 0.5;
    winner_pct = 100.0;
    n_listed = 10;
    min_pairs = 3;
    min_t = 2.0;
  }

let _days_per_week = 7
let _pct = 100.0

(* ---- Episodes ---- *)

let _by_symbol_then_breakout a b =
  [%compare: string * Date.t] (a.symbol, a.breakout) (b.symbol, b.breakout)

(* Within one symbol the last kept episode has the latest peak (its breakout is
   past every earlier kept peak), so checking it alone is enough. *)
let _inside_last_kept kept e =
  match kept with
  | last :: _ ->
      String.equal last.symbol e.symbol && Date.( <= ) e.breakout last.peak
  | [] -> false

let dedupe episodes =
  List.sort episodes ~compare:_by_symbol_then_breakout
  |> List.fold ~init:[] ~f:(fun kept e ->
      if _inside_last_kept kept e then kept else e :: kept)
  |> List.rev

let _fields line = String.split (String.rstrip line) ~on:',' |> Array.of_list

let _column header name =
  match Array.findi header ~f:(fun _ h -> String.equal h name) with
  | Some (i, _) -> i
  | None -> failwithf "monsters CSV: missing column %s" name ()

let _episode_parser header =
  let col = _column header in
  let i_sym = col "symbol" and i_week = col "week_date" in
  let i_run = col "fwd_run_pct" and i_weeks = col "weeks_to_max" in
  fun line ->
    let a = _fields line in
    let get i =
      if i < Array.length a then a.(i)
      else failwithf "monsters CSV: short row: %s" line ()
    in
    let breakout = Date.of_string (get i_week) in
    let weeks = Int.of_string (get i_weeks) in
    {
      symbol = get i_sym;
      breakout;
      peak = Date.add_days breakout (_days_per_week * weeks);
      run_pct = Float.of_string (get i_run);
    }

let parse_episodes_csv ~min_run_pct lines =
  match lines with
  | [] -> []
  | header :: rows ->
      let parse = _episode_parser (_fields header) in
      List.filter rows ~f:(fun l -> not (String.is_empty (String.strip l)))
      |> List.map ~f:parse
      |> List.filter ~f:(fun e -> Float.(e.run_pct >= min_run_pct))
      |> dedupe

let matches e (t : T.trade) =
  String.equal e.symbol t.symbol
  && Date.( <= ) t.entry_date e.peak
  && Date.( >= ) t.exit_date e.breakout

(* ---- Per cell ---- *)

type metrics = {
  catch_rate_pct : float option;
  held_through_pct : float option;
  kept_share : float option;
  pnl_from_list_pct : float option;
  n_off_list_winners : int;
}
[@@deriving sexp]

type cell_capture = {
  arm : string;
  seed : string;
  n_caught : int;
  metrics : metrics;
  caught : episode list;
}
[@@deriving sexp]

let _pct_of n ~total =
  if total = 0 then None else Some (_pct *. Float.of_int n /. Float.of_int total)

(* Share of the window's calendar days inside some matching trade. *)
let _covered_share e (trades : T.trade list) =
  let n_days = Int.max 1 (Date.diff e.peak e.breakout + 1) in
  let covered d =
    List.exists trades ~f:(fun t ->
        Date.( <= ) t.entry_date d && Date.( <= ) d t.exit_date)
  in
  let n =
    List.count (List.init n_days ~f:(Date.add_days e.breakout)) ~f:covered
  in
  Float.of_int n /. Float.of_int n_days

let _log_return pct = Float.log1p (pct /. _pct)

(* G3 for one caught episode: the matching trades' log returns are summed, so
   a leg split across two trades counts once in full. *)
let _kept e (trades : T.trade list) =
  let whole = _log_return e.run_pct in
  let held =
    List.sum (module Float) trades ~f:(fun t -> _log_return t.pnl_percent)
  in
  if Float.(whole > 0.0) && Float.is_finite held then Some (held /. whole)
  else None

let _pnl_from_list (trades : T.trade list) ~on_list =
  let sum ts =
    List.sum (module Float) ts ~f:(fun (t : T.trade) -> t.pnl_dollars)
  in
  let total = sum trades in
  if Float.(total <= 0.0) then None
  else Some (_pct *. sum (List.filter trades ~f:on_list) /. total)

let _table_by_symbol items ~symbol =
  String.Table.of_alist_multi (List.map items ~f:(fun x -> (symbol x, x)))

let _hits episodes (trades : T.trade list) =
  let by_symbol = _table_by_symbol trades ~symbol:(fun t -> t.symbol) in
  List.filter_map episodes ~f:(fun e ->
      match
        Hashtbl.find by_symbol e.symbol
        |> Option.value ~default:[]
        |> List.filter ~f:(matches e)
      with
      | [] -> None
      | ts -> Some (e, ts))

let _metrics config episodes (trades : T.trade list) hits =
  let total = List.length episodes in
  let by_symbol = _table_by_symbol episodes ~symbol:(fun e -> e.symbol) in
  let on_list (t : T.trade) =
    Hashtbl.find by_symbol t.symbol
    |> Option.value_map ~default:false
         ~f:(List.exists ~f:(fun e -> matches e t))
  in
  let held =
    List.count hits ~f:(fun (e, ts) ->
        Float.(_covered_share e ts >= config.held_through_share))
  in
  {
    catch_rate_pct = _pct_of (List.length hits) ~total;
    held_through_pct = _pct_of held ~total;
    kept_share = S.median (List.filter_map hits ~f:(fun (e, ts) -> _kept e ts));
    pnl_from_list_pct = _pnl_from_list trades ~on_list;
    n_off_list_winners =
      List.count trades ~f:(fun t ->
          Float.(t.pnl_percent >= config.winner_pct) && not (on_list t));
  }

let cell_capture config episodes (cell : T.cell) =
  let hits = _hits episodes cell.trades in
  {
    arm = cell.arm;
    seed = cell.seed;
    n_caught = List.length hits;
    metrics = _metrics config episodes cell.trades hits;
    caught = List.map hits ~f:fst;
  }
