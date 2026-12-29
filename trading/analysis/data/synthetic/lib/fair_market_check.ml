open Core

type config = {
  z_limit : float;
  min_price : float;
  week_days : int;
  stop_distance : float;
}
[@@deriving sexp, eq, show]

let default =
  { z_limit = 3.0; min_price = 1.0; week_days = 5; stop_distance = 0.01 }

type result = {
  name : string;
  value : float;
  standard_error : float;
  z : float;
  gated : bool;
  passed : bool;
}
[@@deriving show]

type market = Fair_market_store.market
type stock = Fair_market_store.stock

(* --- Small numeric helpers ------------------------------------------------ *)

let _sum = Array.sum (module Float) ~f:Fn.id
let _square x = x *. x
let _root_sum_squares xs = Float.sqrt (Array.sum (module Float) xs ~f:_square)
let _mean xs = _sum xs /. Float.of_int (Array.length xs)

let _center xs =
  let mean = _mean xs in
  Array.map xs ~f:(fun x -> x -. mean)

(* A flat series has no spread; report z as 0 rather than divide by 0. *)
let _result config ~name ~gated ~value ~standard_error =
  let z =
    if Float.(standard_error > 0.0) then value /. standard_error else 0.0
  in
  let passed = (not gated) || Float.(abs z <= config.z_limit) in
  { name; value; standard_error; z; gated; passed }

(* [sum terms / scale], where each term is one day's (or week's) total. *)
let _of_terms config ~name ~gated ~scale terms =
  _result config ~name ~gated
    ~value:(_sum terms /. scale)
    ~standard_error:(_root_sum_squares terms /. scale)

(* --- End over start ------------------------------------------------------- *)

let _growth (stock : stock) =
  (Array.last stock.closes /. stock.closes.(0)) -. 1.0

let end_over_start config (market : market) =
  let days = Array.length market.index_closes in
  let change day (stock : stock) =
    (stock.closes.(day) -. stock.closes.(day - 1)) /. stock.closes.(0)
  in
  let terms =
    Array.init (days - 1) ~f:(fun t ->
        List.sum (module Float) market.stocks ~f:(change (t + 1)))
  in
  _of_terms config ~name:"end/start - 1" ~gated:true
    ~scale:(Float.of_int (List.length market.stocks))
    terms

let naive_end_over_start config (market : market) =
  let growth = Array.of_list_map market.stocks ~f:_growth in
  let count = Float.of_int (Array.length growth) in
  _result config ~name:"end/start - 1, stocks as independent" ~gated:false
    ~value:(_mean growth)
    ~standard_error:(_root_sum_squares (_center growth) /. count)

(* --- Returns -------------------------------------------------------------- *)

(* Simple returns over [horizon] days, end to end. [None] where the price before
   the step is below the floor. *)
let _returns config ~horizon (stock : stock) =
  let steps = (Array.length stock.closes - 1) / horizon in
  Array.init steps ~f:(fun k ->
      let before = stock.closes.(k * horizon) in
      let after = stock.closes.((k + 1) * horizon) in
      Option.some_if
        Float.(before >= config.min_price)
        ((after /. before) -. 1.0))

let _cross_mean series t =
  let present = List.filter_map series ~f:(fun returns -> returns.(t)) in
  if List.is_empty present then 0.0
  else
    List.sum (module Float) present ~f:Fn.id
    /. Float.of_int (List.length present)

let _cross_means series =
  match series with
  | [] -> [||]
  | first :: _ -> Array.init (Array.length first) ~f:(_cross_mean series)

(* Intercept of [ys] on [xs]. Its error allows the spread to differ by day. *)
let _intercept ~xs ~ys =
  let centered = _center xs in
  let sxx = Array.sum (module Float) centered ~f:_square in
  let slope = _sum (Array.map2_exn centered ys ~f:( *. )) /. sxx in
  let mean_x = _mean xs in
  let intercept = _mean ys -. (slope *. mean_x) in
  let share = 1.0 /. Float.of_int (Array.length xs) in
  let error x y =
    let residual = y -. intercept -. (slope *. x) in
    residual *. (share -. (mean_x *. (x -. mean_x) /. sxx))
  in
  (intercept, _root_sum_squares (Array.map2_exn xs ys ~f:error))

let hedged_drift config (market : market) =
  let ys =
    List.map market.stocks ~f:(_returns config ~horizon:1) |> _cross_means
  in
  let xs =
    Array.init (Array.length ys) ~f:(fun t ->
        (market.index_closes.(t + 1) /. market.index_closes.(t)) -. 1.0)
  in
  let value, standard_error = _intercept ~xs ~ys in
  _result config ~name:"daily drift, index removed" ~gated:true ~value
    ~standard_error

(* --- Autocorrelation ------------------------------------------------------ *)

(* Returns around the cross-stock mean, in units of the stock's own spread, so
   that volatile stocks do not dominate. *)
let _standardized returns ~means =
  let around =
    Array.mapi returns ~f:(fun t -> Option.map ~f:(fun r -> r -. means.(t)))
  in
  let present = Array.filter_opt around in
  let count = Float.of_int (Int.max 1 (Array.length present)) in
  let sd = Float.sqrt (Array.sum (module Float) present ~f:_square /. count) in
  if Float.(sd > 0.0) then
    Array.map around ~f:(Option.map ~f:(fun e -> e /. sd))
  else Array.map around ~f:(fun _ -> None)

let _lag_product t series =
  match (series.(t), series.(t + 1)) with
  | Some before, Some after -> Some (before *. after)
  | None, _ | _, None -> None

let _autocorrelation config (market : market) ~name ~horizon =
  let returns = List.map market.stocks ~f:(_returns config ~horizon) in
  let means = _cross_means returns in
  let series = List.map returns ~f:(_standardized ~means) in
  let pairs = ref 0 in
  let term t =
    let products = List.filter_map series ~f:(_lag_product t) in
    pairs := !pairs + List.length products;
    List.sum (module Float) products ~f:Fn.id
  in
  let terms = Array.init (Int.max 0 (Array.length means - 1)) ~f:term in
  _of_terms config ~name ~gated:true
    ~scale:(Float.of_int (Int.max 1 !pairs))
    terms

let daily_autocorrelation config market =
  _autocorrelation config market ~name:"daily autocorrelation" ~horizon:1

let weekly_autocorrelation config market =
  _autocorrelation config market ~name:"weekly autocorrelation"
    ~horizon:config.week_days

(* --- Volume --------------------------------------------------------------- *)

(* Signs around the log return a fair game would have on average: minus half the
   variance. The stock's own mean would not do, because the luck of one market
   moves it for all stocks at once. *)
let _signs log_returns =
  let count = Float.of_int (Array.length log_returns) in
  let variance = Array.sum (module Float) log_returns ~f:_square /. count in
  Array.map log_returns ~f:(fun r ->
      Float.robust_sign (r +. (variance /. 2.0)) |> Sign.to_float)

let _log_returns (stock : stock) =
  let logs = Array.map stock.closes ~f:Float.log in
  Array.init (Array.length logs - 1) ~f:(fun t -> logs.(t + 1) -. logs.(t))

(* Day by day: standardized log volume times the sign of the return. *)
let _volume_sign_products (stock : stock) =
  let log_volumes =
    Array.subo stock.volumes ~pos:1 |> Array.map ~f:Float.log |> _center
  in
  let count = Float.of_int (Array.length log_volumes) in
  let sd = _root_sum_squares log_volumes /. Float.sqrt count in
  let scale = if Float.(sd > 0.0) then sd else 1.0 in
  Array.map2_exn log_volumes
    (_signs (_log_returns stock))
    ~f:(fun v s -> v *. s /. scale)

let volume_sign config (market : market) =
  let products = List.map market.stocks ~f:_volume_sign_products in
  let days = Array.length market.index_closes - 1 in
  let terms =
    Array.init days ~f:(fun t ->
        List.sum (module Float) products ~f:(fun p -> p.(t)))
  in
  _of_terms config ~name:"volume vs sign of return" ~gated:true
    ~scale:(Float.of_int (days * List.length market.stocks))
    terms

(* --- Stop fills ----------------------------------------------------------- *)

(* Gains to the close of the imaginary stops that this bar touches. *)
let _stop_gains config (stock : stock) day =
  let open_ = stock.opens.(day) and close = stock.closes.(day) in
  let buy = open_ *. (1.0 +. config.stop_distance) in
  let sell = open_ *. (1.0 -. config.stop_distance) in
  List.filter_opt
    [
      Option.some_if Float.(stock.highs.(day) >= buy) ((close /. buy) -. 1.0);
      Option.some_if Float.(stock.lows.(day) <= sell) (1.0 -. (close /. sell));
    ]

let stop_fill config (market : market) =
  let fills = ref 0 in
  let day_total day =
    let gains =
      List.concat_map market.stocks ~f:(fun stock ->
          if Float.(stock.opens.(day) < config.min_price) then []
          else _stop_gains config stock day)
    in
    fills := !fills + List.length gains;
    List.sum (module Float) gains ~f:Fn.id
  in
  let totals = Array.init (Array.length market.index_closes) ~f:day_total in
  _of_terms config ~name:"gain per stop filled at its trigger" ~gated:false
    ~scale:(Float.of_int (Int.max 1 !fills))
    totals

let run config market =
  List.map
    [
      end_over_start;
      naive_end_over_start;
      hedged_drift;
      daily_autocorrelation;
      weekly_autocorrelation;
      volume_sign;
      stop_fill;
    ] ~f:(fun check -> check config market)

let passed results = List.for_all results ~f:(fun r -> r.passed)
