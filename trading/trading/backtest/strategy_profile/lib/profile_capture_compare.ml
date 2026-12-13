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

type vs_reference = {
  reference : string;
  n_pairs : int;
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
  {
    arm;
    n_cells = List.length mine;
    mean_catch_rate = S.mean rates;
    sd_catch_rate = S.sample_sd rates;
    seed_jaccard = _mean_jaccard (_all_pairs mine);
    vs_reference = None;
  }

(* Mean G1 of the two arms within the larger of their seed SDs. *)
let _within_noise ~(arm : arm_capture) ~(ref_ : arm_capture) =
  let open Option.Let_syntax in
  let%map ga = arm.mean_catch_rate
  and gr = ref_.mean_catch_rate
  and sa = arm.sd_catch_rate
  and sr = ref_.sd_catch_rate in
  Float.(abs (ga -. gr) <= max sa sr)

(* Jaccard vs reference no lower than the lower of the two seed baselines. *)
let _same_winners ~(arm : arm_capture) ~(ref_ : arm_capture) jaccard_vs_ref =
  let open Option.Let_syntax in
  let%map j = jaccard_vs_ref
  and ba = arm.seed_jaccard
  and br = ref_.seed_jaccard in
  Float.(j >= min ba br)

let _reading ~arm ~ref_ jaccard_vs_ref =
  match (_within_noise ~arm ~ref_, _same_winners ~arm ~ref_ jaccard_vs_ref) with
  | Some false, _ -> Changes_capture
  | Some true, Some true -> Redraw
  | Some true, Some false -> Different_winners
  | None, _ | Some true, None -> Undetermined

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
    min_run_pct = config.min_run_pct;
    held_through_share = config.held_through_share;
    winner_pct = config.winner_pct;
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
