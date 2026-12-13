(** Big-winner capture across seeds and arms (aspect G). See .mli. *)

open Core
module P = Profile_capture
module S = Profile_stats

module Episode_set = Set.Make (struct
  type t = P.episode [@@deriving sexp, compare]
end)

let jaccard a b =
  let a = Episode_set.of_list a and b = Episode_set.of_list b in
  let union = Set.length (Set.union a b) in
  if union = 0 then None
  else Some (Float.of_int (Set.length (Set.inter a b)) /. Float.of_int union)

type reading = Redraw | Changes_capture | Different_winners | Undetermined
[@@deriving sexp, equal]

type paired_diff = { mean_diff : float; sd_diff : float; t_stat : float option }
[@@deriving sexp]

type vs_reference = {
  reference : string;
  n_pairs : int;
  caught_diff : paired_diff option;
  jaccard_vs_ref : float option;
  mean_only_arm : float option;
  mean_only_ref : float option;
  reading : reading;
  arm_only_top : P.episode list;
  ref_only_top : P.episode list;
}
[@@deriving sexp]

type arm_capture = {
  arm : string;
  n_cells : int;
  mean_catch_rate : float option;
  mean_caught : float option;
  sd_caught : float option;
  seed_jaccard : float option;
  vs_reference : vs_reference option;
}
[@@deriving sexp]

type capture = {
  n_episodes : int;
  config : P.config;
  cells : P.cell_capture list;
  arms : arm_capture list;
}
[@@deriving sexp]

let _cells_of cells arm =
  List.filter cells ~f:(fun (c : P.cell_capture) -> String.equal c.arm arm)

let rec _all_pairs = function
  | [] -> []
  | x :: rest -> List.map rest ~f:(fun y -> (x, y)) @ _all_pairs rest

let _mean_jaccard pairs =
  S.mean
    (List.filter_map pairs
       ~f:(fun ((a : P.cell_capture), (b : P.cell_capture)) ->
         jaccard a.caught b.caught))

let _arm_base cells arm =
  let mine = _cells_of cells arm in
  let rates =
    List.filter_map mine ~f:(fun (c : P.cell_capture) ->
        c.metrics.catch_rate_pct)
  in
  let counts =
    List.map mine ~f:(fun (c : P.cell_capture) -> Float.of_int c.n_caught)
  in
  {
    arm;
    n_cells = List.length mine;
    mean_catch_rate = S.mean rates;
    mean_caught = S.mean counts;
    sd_caught = S.sample_sd counts;
    seed_jaccard = _mean_jaccard (_all_pairs mine);
    vs_reference = None;
  }

(* Per paired seed, d = caught(arm) - caught(ref); [None] below 2 pairs. *)
let _paired_diff pairs =
  let d =
    List.map pairs ~f:(fun ((c : P.cell_capture), (r : P.cell_capture)) ->
        Float.of_int (c.n_caught - r.n_caught))
  in
  let n = Float.of_int (List.length d) in
  let open Option.Let_syntax in
  let%map mean_diff = S.mean d and sd_diff = S.sample_sd d in
  let t_stat =
    if Float.(sd_diff > 0.0) then Some (mean_diff /. (sd_diff /. Float.sqrt n))
    else None
  in
  { mean_diff; sd_diff; t_stat }

(* [Some true] when the paired test fires. A zero SD fires on any non-zero mean
   difference and not on a zero one. [None] below [min_pairs]. *)
let _capture_changes (config : P.config) ~n_pairs diff =
  if n_pairs < config.min_pairs then None
  else
    Option.map diff ~f:(fun d ->
        match d.t_stat with
        | Some t -> Float.(abs t >= config.min_t)
        | None -> Float.(d.mean_diff <> 0.0))

(* Jaccard vs reference no lower than the lower of the two seed baselines. *)
let _same_winners ~(arm : arm_capture) ~(ref_ : arm_capture) jaccard_vs_ref =
  let open Option.Let_syntax in
  let%map j = jaccard_vs_ref
  and ba = arm.seed_jaccard
  and br = ref_.seed_jaccard in
  Float.(j >= min ba br)

let _reading ~changes ~same_winners =
  match (changes, same_winners) with
  | Some true, _ -> Changes_capture
  | Some false, Some true -> Redraw
  | Some false, Some false -> Different_winners
  | None, _ | Some false, None -> Undetermined

let _caught_union cells =
  Episode_set.union_list
    (List.map cells ~f:(fun (c : P.cell_capture) ->
         Episode_set.of_list c.caught))

let _top_only (config : P.config) ~mine ~theirs =
  Set.diff (_caught_union mine) (_caught_union theirs)
  |> Set.to_list
  |> List.sort ~compare:(fun (a : P.episode) b ->
      Float.compare b.run_pct a.run_pct)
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
  let n_pairs = List.length pairs and caught_diff = _paired_diff pairs in
  let mean_of f = S.mean (List.map pairs ~f) in
  let reading =
    _reading
      ~changes:(_capture_changes config ~n_pairs caught_diff)
      ~same_winners:(_same_winners ~arm ~ref_ jaccard_vs_ref)
  in
  {
    reference = ref_.arm;
    n_pairs;
    caught_diff;
    jaccard_vs_ref;
    mean_only_arm = mean_of (fun (c, r) -> _n_only c.caught r.caught);
    mean_only_ref = mean_of (fun (c, r) -> _n_only r.caught c.caught);
    reading;
    arm_only_top = _top_only config ~mine ~theirs:refs;
    ref_only_top = _top_only config ~mine:refs ~theirs:mine;
  }

let capture (config : P.config) ~reference episodes cells =
  let cells = List.map cells ~f:(P.cell_capture config episodes) in
  let bases =
    List.map cells ~f:(fun (c : P.cell_capture) -> c.arm)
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
    config;
    cells;
    arms = List.map bases ~f:with_ref;
  }

let strip_tickers c =
  let strip_cell (x : P.cell_capture) = { x with caught = [] } in
  let strip_ref v = { v with arm_only_top = []; ref_only_top = [] } in
  let strip_arm (a : arm_capture) =
    { a with vs_reference = Option.map a.vs_reference ~f:strip_ref }
  in
  {
    c with
    cells = List.map c.cells ~f:strip_cell;
    arms = List.map c.arms ~f:strip_arm;
  }
