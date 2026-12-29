open Core

type source = {
  rng : Stdlib.Random.State.t;
  share_roots : float array;
  omega : float;
  alpha : float;
  beta : float;
  mutable variance : float;
}

type recorded = { shocks : float array; variances : float array }

let _two_pi = 2.0 *. Float.pi

(* Box-Muller. [1 - u] keeps the argument of the log above zero. *)
let normal rng =
  let u = 1.0 -. Stdlib.Random.State.float rng 1.0 in
  let angle = _two_pi *. Stdlib.Random.State.float rng 1.0 in
  Float.sqrt (-2.0 *. Float.log u) *. Float.cos angle

let step_shares ~intraday_steps ~overnight_share =
  let each = (1.0 -. overnight_share) /. Float.of_int intraday_steps in
  Array.init (intraday_steps + 1) ~f:(fun step ->
      if step = 0 then overnight_share else each)

let create ~rng ~shares ~daily_variance ~alpha ~beta =
  {
    rng;
    share_roots = Array.map shares ~f:Float.sqrt;
    omega = (1.0 -. alpha -. beta) *. daily_variance;
    alpha;
    beta;
    variance = daily_variance;
  }

let next_day t ~into ~pos =
  let used = t.variance in
  let sd = Float.sqrt used in
  let total = ref 0.0 in
  for step = 0 to Array.length t.share_roots - 1 do
    let shock = sd *. t.share_roots.(step) *. normal t.rng in
    into.(pos + step) <- shock;
    total := !total +. shock
  done;
  t.variance <- t.omega +. (t.alpha *. !total *. !total) +. (t.beta *. used);
  used

let record t ~days =
  let steps = Array.length t.share_roots in
  let shocks = Array.create ~len:(days * steps) 0.0 in
  let variances =
    Array.init days ~f:(fun day -> next_day t ~into:shocks ~pos:(day * steps))
  in
  { shocks; variances }
