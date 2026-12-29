open Core

let _price_decimals = 4
let price_tick = 1e-4

let step_log_return ~shock ~variance ~drift =
  shock -. (variance /. 2.0) +. drift

let _quote log_price =
  Float.max price_tick
    (Float.round_decimal (Float.exp log_price) ~decimal_digits:_price_decimals)

type t = {
  shocks : float array;  (** Total zero-mean shock of each step. *)
  variance : float;  (** Total variance of the day. *)
  drift : float;
}

type log_bar = { open_ : float; high : float; low : float; close : float }

(* Highest point of a continuous path of the given variance between two known
   ends, with [u] uniform. The lowest point is its mirror image. *)
let _bridge_high ~from ~until ~variance u =
  let gap = until -. from in
  (from +. until
  +. Float.sqrt ((gap *. gap) -. (2.0 *. variance *. Float.log (1.0 -. u))))
  /. 2.0

let _step_extremes ~extremes ~from ~until ~variance =
  match extremes with
  | None -> (Float.max from until, Float.min from until)
  | Some rng ->
      let u () = Stdlib.Random.State.float rng 1.0 in
      let high = _bridge_high ~from ~until ~variance (u ()) in
      let low =
        -._bridge_high ~from:(-.from) ~until:(-.until) ~variance (u ())
      in
      (high, low)

let walk ~shares ~extremes ~from day =
  let step_return step =
    step_log_return ~shock:day.shocks.(step)
      ~variance:(day.variance *. shares.(step))
      ~drift:(day.drift *. shares.(step))
  in
  let open_ = from +. step_return 0 in
  let price = ref open_ and high = ref open_ and low = ref open_ in
  for step = 1 to Array.length shares - 1 do
    let until = !price +. step_return step in
    let step_high, step_low =
      _step_extremes ~extremes ~from:!price ~until
        ~variance:(day.variance *. shares.(step))
    in
    high := Float.max !high step_high;
    low := Float.min !low step_low;
    price := until
  done;
  { open_; high = !high; low = !low; close = !price }

(* --- Volume --------------------------------------------------------------- *)

let _mean_abs_normal = Float.sqrt (2.0 /. Float.pi)

let volume (config : Fair_market_config.volume) ~rng ~log_level ~long_run_sd day
    =
  let move =
    Float.abs (Array.sum (module Float) day.shocks ~f:Fn.id) /. long_run_sd
  in
  let log_volume =
    log_level
    +. (config.move_sensitivity *. (move -. _mean_abs_normal))
    +. (config.noise_sd *. Fair_shock.normal rng)
  in
  Int.max 1 (Float.iround_nearest_exn (Float.exp log_volume))

(* --- Drift regimes -------------------------------------------------------- *)

let _regimes = [| -1.0; 0.0; 1.0 |]

(* Moves to one of the two other regimes. *)
let _next_regime rng current =
  let step = 1 + Stdlib.Random.State.int rng (Array.length _regimes - 1) in
  (current + step) % Array.length _regimes

(* The day's drift, for each day. *)
let drifts (config : Fair_market_config.t) ~rng ~days =
  let daily = config.trend.annual_drift /. config.calendar.days_per_year in
  let switch_probability = 1.0 /. config.trend.mean_duration_days in
  let regime = ref (Stdlib.Random.State.int rng (Array.length _regimes)) in
  Array.init days ~f:(fun _ ->
      if Float.(Stdlib.Random.State.float rng 1.0 < switch_probability) then
        regime := _next_regime rng !regime;
      _regimes.(!regime) *. daily)

let bar ~date ~volume (log_bar : log_bar) : Types.Daily_price.t =
  let close = _quote log_bar.close in
  {
    date;
    open_price = _quote log_bar.open_;
    high_price = _quote log_bar.high;
    low_price = _quote log_bar.low;
    close_price = close;
    adjusted_close = close;
    volume;
    active_through = None;
  }
