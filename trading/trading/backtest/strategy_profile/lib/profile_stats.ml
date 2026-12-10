(** Numeric helpers. See .mli. *)

open Core

(** Smallest sample for the quadratic fit and the quintile buckets: one pair per
    bucket. Same floor as the simulator's antifragility metrics. *)
let _min_fit_samples = 5

let _n_buckets = 5

(** Exponent of m2 in the moment skewness m3 / m2^1.5. *)
let _skew_exponent = 1.5

(** Determinant below which the 3x3 normal-equation matrix is singular. *)
let _det_tolerance = 1e-12

let _sum xs = List.fold xs ~init:0.0 ~f:( +. )

let mean = function
  | [] -> None
  | xs -> Some (_sum xs /. Float.of_int (List.length xs))

let _central_moment xs ~mu ~k =
  _sum (List.map xs ~f:(fun x -> Float.int_pow (x -. mu) k))
  /. Float.of_int (List.length xs)

let sample_sd xs =
  let n = List.length xs in
  if n < 2 then None
  else
    let mu = Option.value_exn (mean xs) in
    let ss = _sum (List.map xs ~f:(fun x -> Float.square (x -. mu))) in
    Some (Float.sqrt (ss /. Float.of_int (n - 1)))

let _skew_of xs ~mu =
  let m2 = _central_moment xs ~mu ~k:2 in
  if Float.(m2 <= 0.0) then None
  else Some (_central_moment xs ~mu ~k:3 /. Float.( ** ) m2 _skew_exponent)

let skewness xs =
  match mean xs with
  | Some mu when List.length xs >= 3 -> _skew_of xs ~mu
  | _ -> None

let median xs =
  let sorted = List.sort xs ~compare:Float.compare |> Array.of_list in
  let n = Array.length sorted in
  if n = 0 then None
  else if n % 2 = 1 then Some sorted.(n / 2)
  else Some ((sorted.((n / 2) - 1) +. sorted.(n / 2)) /. 2.0)

(* ---- Quadratic OLS (mirrors Antifragility_computer) ---- *)

type _sums = {
  n : float;
  sx : float;
  sx2 : float;
  sx3 : float;
  sx4 : float;
  sy : float;
  sxy : float;
  sx2y : float;
}

let _add s (y, x) =
  let x2 = x *. x in
  {
    n = s.n +. 1.0;
    sx = s.sx +. x;
    sx2 = s.sx2 +. x2;
    sx3 = s.sx3 +. (x2 *. x);
    sx4 = s.sx4 +. (x2 *. x2);
    sy = s.sy +. y;
    sxy = s.sxy +. (x *. y);
    sx2y = s.sx2y +. (x2 *. y);
  }

let _zero =
  {
    n = 0.0;
    sx = 0.0;
    sx2 = 0.0;
    sx3 = 0.0;
    sx4 = 0.0;
    sy = 0.0;
    sxy = 0.0;
    sx2y = 0.0;
  }

let _det33 s =
  (s.n *. ((s.sx2 *. s.sx4) -. (s.sx3 *. s.sx3)))
  -. (s.sx *. ((s.sx *. s.sx4) -. (s.sx3 *. s.sx2)))
  +. (s.sx2 *. ((s.sx *. s.sx3) -. (s.sx2 *. s.sx2)))

(* Cramer's rule: third column of X'X replaced by X'y. *)
let _gamma_numerator s =
  (s.n *. ((s.sx2 *. s.sx2y) -. (s.sxy *. s.sx3)))
  -. (s.sx *. ((s.sx *. s.sx2y) -. (s.sxy *. s.sx2)))
  +. (s.sy *. ((s.sx *. s.sx3) -. (s.sx2 *. s.sx2)))

let _gamma_of_sums s =
  let det = _det33 s in
  if Float.(abs det < _det_tolerance) then None
  else Some (_gamma_numerator s /. det)

let quadratic_gamma pairs =
  if List.length pairs < _min_fit_samples then None
  else _gamma_of_sums (List.fold pairs ~init:_zero ~f:_add)

let _buckets pairs =
  let sorted =
    List.sort pairs ~compare:(fun (_, a) (_, b) -> Float.compare a b)
    |> Array.of_list
  in
  let n = Array.length sorted in
  let size = n / _n_buckets in
  List.init _n_buckets ~f:(fun i ->
      let stop = if i = _n_buckets - 1 then n else (i + 1) * size in
      Array.sub sorted ~pos:(i * size) ~len:(stop - (i * size))
      |> Array.to_list |> List.map ~f:fst)

let bucket_asymmetry pairs =
  if List.length pairs < _min_fit_samples then None
  else
    match List.map (_buckets pairs) ~f:(fun b -> Option.value_exn (mean b)) with
    | [ q1; q2; q3; q4; q5 ] ->
        let middle = q2 +. q3 +. q4 in
        if Float.(middle = 0.0) then None else Some ((q1 +. q5) /. middle)
    | _ -> None

let _beta_of pairs =
  let my = Option.value_exn (mean (List.map pairs ~f:fst)) in
  let mx = Option.value_exn (mean (List.map pairs ~f:snd)) in
  let cov = _sum (List.map pairs ~f:(fun (y, x) -> (y -. my) *. (x -. mx))) in
  let var = _sum (List.map pairs ~f:(fun (_, x) -> Float.square (x -. mx))) in
  if Float.(var = 0.0) then None else Some (cov /. var)

let beta pairs = if List.length pairs < 2 then None else _beta_of pairs

let capture ~up pairs =
  let keep (_, x) = if up then Float.(x > 0.0) else Float.(x < 0.0) in
  let sel = List.filter pairs ~f:keep in
  match (mean (List.map sel ~f:fst), mean (List.map sel ~f:snd)) with
  | Some my, Some mx when Float.(mx <> 0.0) -> Some (my /. mx)
  | _ -> None

(* ---- Weekly resampling ---- *)

let _friday = Day_of_week.to_int Day_of_week.Fri

let week_key d =
  let offset =
    match Date.day_of_week d with
    | Day_of_week.Sat -> -1
    | dow -> _friday - Day_of_week.to_int dow
  in
  Date.add_days d offset

let weekly_closes daily =
  List.fold daily ~init:[] ~f:(fun acc (d, v) ->
      let k = week_key d in
      match acc with
      | (k', _) :: rest when Date.equal k k' -> (k, v) :: rest
      | _ -> (k, v) :: acc)
  |> List.rev

let _pct_return prev curr = ((curr /. prev) -. 1.0) *. 100.0

let rec consecutive_pairs = function
  | a :: (b :: _ as rest) -> (a, b) :: consecutive_pairs rest
  | [] | [ _ ] -> []

let paired_weekly_returns ~strategy ~index =
  let idx = Date.Map.of_alist_reduce (weekly_closes index) ~f:(fun _ b -> b) in
  let common =
    List.filter_map (weekly_closes strategy) ~f:(fun (k, s) ->
        Map.find idx k |> Option.map ~f:(fun i -> (k, s, i)))
  in
  consecutive_pairs common
  |> List.filter_map ~f:(fun ((_, s0, i0), (k, s1, i1)) ->
      if Float.(s0 <= 0.0 || i0 <= 0.0) then None
      else Some (k, _pct_return s0 s1, _pct_return i0 i1))

let value_on_or_before series d =
  List.fold_until series ~init:None
    ~f:(fun acc (d', v) ->
      if Date.( > ) d' d then Continue_or_stop.Stop acc else Continue (Some v))
    ~finish:Fn.id
