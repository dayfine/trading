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

module Episode_set = Set.Make (struct
  type t = episode [@@deriving sexp, compare]
end)

type config = {
  min_run_pct : float;
  held_through_share : float;
  winner_pct : float;
  n_listed : int;
}

let default_config =
  {
    min_run_pct = 100.0;
    held_through_share = 0.5;
    winner_pct = 100.0;
    n_listed = 10;
  }

let _days_per_week = 7
let _pct = 100.0

(* ---- Episodes ---- *)

let _by_symbol_then_breakout a b =
  [%compare: string * Date.t] (a.symbol, a.breakout) (b.symbol, b.breakout)

(* Within one symbol the last kept episode has the latest peak (its breakout is
   past every earlier kept peak), so checking it alone is enough. *)
let dedupe episodes =
  List.sort episodes ~compare:_by_symbol_then_breakout
  |> List.fold ~init:[] ~f:(fun kept e ->
      match kept with
      | last :: _
        when String.equal last.symbol e.symbol
             && Date.( <= ) e.breakout last.peak ->
          kept
      | _ -> e :: kept)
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

(* ---- Across seeds and arms ---- *)

let jaccard a b =
  let a = Episode_set.of_list a and b = Episode_set.of_list b in
  let union = Set.length (Set.union a b) in
  if union = 0 then None
  else Some (Float.of_int (Set.length (Set.inter a b)) /. Float.of_int union)

type reading = Redraw | Changes_capture | Different_winners | Undetermined
[@@deriving sexp, equal]

type vs_reference = {
  reference : string;
  n_pairs : int;
  jaccard_vs_ref : float option;
  mean_only_arm : float option;
  mean_only_ref : float option;
  reading : reading;
  arm_only_top : episode list;
  ref_only_top : episode list;
}
[@@deriving sexp]

type arm_capture = {
  arm : string;
  n_cells : int;
  mean_catch_rate : float option;
  sd_catch_rate : float option;
  seed_jaccard : float option;
  vs_reference : vs_reference option;
}
[@@deriving sexp]

type capture = {
  n_episodes : int;
  min_run_pct : float;
  held_through_share : float;
  winner_pct : float;
  cells : cell_capture list;
  arms : arm_capture list;
}
[@@deriving sexp]

let _cells_of cells arm =
  List.filter cells ~f:(fun (c : cell_capture) -> String.equal c.arm arm)

let rec _all_pairs = function
  | [] -> []
  | x :: rest -> List.map rest ~f:(fun y -> (x, y)) @ _all_pairs rest

let _mean_jaccard pairs =
  S.mean
    (List.filter_map pairs ~f:(fun ((a : cell_capture), (b : cell_capture)) ->
         jaccard a.caught b.caught))

let _arm_base cells arm =
  let mine = _cells_of cells arm in
  let rates = List.filter_map mine ~f:(fun c -> c.metrics.catch_rate_pct) in
  {
    arm;
    n_cells = List.length mine;
    mean_catch_rate = S.mean rates;
    sd_catch_rate = S.sample_sd rates;
    seed_jaccard = _mean_jaccard (_all_pairs mine);
    vs_reference = None;
  }

let _reading ~(arm : arm_capture) ~(ref_ : arm_capture) jaccard_vs_ref =
  match
    ( (arm.mean_catch_rate, ref_.mean_catch_rate),
      (arm.sd_catch_rate, ref_.sd_catch_rate) )
  with
  | (Some ga, Some gr), (Some sa, Some sr) -> (
      if Float.(abs (ga -. gr) > max sa sr) then Changes_capture
      else
        match (jaccard_vs_ref, arm.seed_jaccard, ref_.seed_jaccard) with
        | Some j, Some ba, Some br ->
            if Float.(j >= min ba br) then Redraw else Different_winners
        | _ -> Undetermined)
  | _ -> Undetermined

let _caught_union cells =
  Episode_set.union_list
    (List.map cells ~f:(fun (c : cell_capture) -> Episode_set.of_list c.caught))

let _top_only config ~mine ~theirs =
  Set.diff (_caught_union mine) (_caught_union theirs)
  |> Set.to_list
  |> List.sort ~compare:(fun a b -> Float.compare b.run_pct a.run_pct)
  |> Fn.flip List.take config.n_listed

let _n_only a b =
  Float.of_int
    (Set.length (Set.diff (Episode_set.of_list a) (Episode_set.of_list b)))

let _vs_reference config cells ~(ref_ : arm_capture) (arm : arm_capture) =
  let mine = _cells_of cells arm.arm and refs = _cells_of cells ref_.arm in
  let pairs =
    List.filter_map mine ~f:(fun c ->
        List.find refs ~f:(fun r -> String.equal r.seed c.seed)
        |> Option.map ~f:(fun r -> (c, r)))
  in
  let jaccard_vs_ref = _mean_jaccard pairs in
  let mean_of f = S.mean (List.map pairs ~f) in
  {
    reference = ref_.arm;
    n_pairs = List.length pairs;
    jaccard_vs_ref;
    mean_only_arm = mean_of (fun (c, r) -> _n_only c.caught r.caught);
    mean_only_ref = mean_of (fun (c, r) -> _n_only r.caught c.caught);
    reading = _reading ~arm ~ref_ jaccard_vs_ref;
    arm_only_top = _top_only config ~mine ~theirs:refs;
    ref_only_top = _top_only config ~mine:refs ~theirs:mine;
  }

let capture config ~reference episodes cells =
  let cells = List.map cells ~f:(cell_capture config episodes) in
  let bases =
    List.map cells ~f:(fun (c : cell_capture) -> c.arm)
    |> List.stable_dedup ~compare:String.compare
    |> List.map ~f:(_arm_base cells)
  in
  let ref_ =
    Option.bind reference ~f:(fun r ->
        List.find bases ~f:(fun (b : arm_capture) -> String.equal b.arm r))
  in
  let with_ref (b : arm_capture) =
    match ref_ with
    | Some r when not (String.equal r.arm b.arm) ->
        { b with vs_reference = Some (_vs_reference config cells ~ref_:r b) }
    | _ -> b
  in
  {
    n_episodes = List.length episodes;
    min_run_pct = config.min_run_pct;
    held_through_share = config.held_through_share;
    winner_pct = config.winner_pct;
    cells;
    arms = List.map bases ~f:with_ref;
  }

let strip_tickers c =
  let strip_cell (x : cell_capture) = { x with caught = [] } in
  let strip_ref v = { v with arm_only_top = []; ref_only_top = [] } in
  let strip_arm (a : arm_capture) =
    { a with vs_reference = Option.map a.vs_reference ~f:strip_ref }
  in
  {
    c with
    cells = List.map c.cells ~f:strip_cell;
    arms = List.map c.arms ~f:strip_arm;
  }
