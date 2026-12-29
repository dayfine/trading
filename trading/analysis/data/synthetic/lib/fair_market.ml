open Core

type role =
  | Stock of { sector : string }
  | Index
  | Sector_etf of { sector : string }
  | Global_index
[@@deriving show, eq]

type series = {
  symbol : string;
  role : role;
  bars : Types.Daily_price.t list;
  window : Fair_winners.window option;
}

(* What makes one series different from another. *)
type instrument = {
  stream_index : int;
      (** Names its random streams: >= 1 for stocks, < 0 else. *)
  symbol : string;
  role : role;
  market_beta : float;  (** Also the first of the [loadings]. *)
  loadings : (float * Fair_shock.recorded) list;
  own_annual : float;
  start_price : float;
  start_dollars : float;
  window : Fair_winners.window option;
}

(* Separate random streams, so that switching one part of the model on or off
   leaves the draws of the others unchanged. A stream's place in the list seeds
   it: add new ones at the end. *)
type stream =
  | Market
  | Sector
  | Traits
  | Own
  | Volume
  | Regime
  | Extremes
  | Winners
[@@deriving enumerate, eq]

let _stream_id stream =
  fst (List.findi_exn all_of_stream ~f:(fun _ s -> equal_stream s stream))

let _rng ~seed stream index =
  Stdlib.Random.State.make [| seed; _stream_id stream; index |]

let weekdays (calendar : Fair_market_config.calendar) =
  Date.dates_between ~min:calendar.start_date
    ~max:(Fair_market_config.last_date calendar)
  |> List.filter ~f:Date.is_weekday

let _regime_drifts (config : Fair_market_config.t) ~seed ~days instrument =
  match instrument.role with
  | Stock _ when config.trend.enabled ->
      Fair_day.drifts config
        ~rng:(_rng ~seed Regime instrument.stream_index)
        ~days
  | Stock _ | Index | Sector_etf _ | Global_index -> Array.create ~len:days 0.0

(* Each day's drift: the stock's own regimes, if on, plus its share of the
   index's. *)
let _drifts_of (config : Fair_market_config.t) ~seed ~days instrument =
  let index_daily =
    config.index_annual_drift /. config.calendar.days_per_year
  in
  let shared = instrument.market_beta *. index_daily in
  Array.map (_regime_drifts config ~seed ~days instrument) ~f:(fun own ->
      own +. shared)

(* --- One series ----------------------------------------------------------- *)

type grid = {
  config : Fair_market_config.t;
  seed : int;
  dates : Date.t list;
  shares : float array;
}

let _daily_variance grid annual =
  annual *. annual /. grid.config.calendar.days_per_year

let _source grid stream index ~annual =
  Fair_shock.create
    ~rng:(_rng ~seed:grid.seed stream index)
    ~shares:grid.shares
    ~daily_variance:(_daily_variance grid annual)
    ~alpha:grid.config.volatility.garch_alpha
    ~beta:grid.config.volatility.garch_beta

(* Adds the shared factors' shocks for [day] to [shocks] and returns the
   variance they contribute. *)
let _add_factor ~day ~shocks variance (loading, (factor : Fair_shock.recorded))
    =
  let steps = Array.length shocks in
  for step = 0 to steps - 1 do
    shocks.(step) <-
      shocks.(step) +. (loading *. factor.shocks.((day * steps) + step))
  done;
  variance +. (loading *. loading *. factor.variances.(day))

let _long_run_sd grid instrument =
  let factor_variance (loading, (factor : Fair_shock.recorded)) =
    (* The first day runs at the long-run variance. *)
    loading *. loading *. factor.variances.(0)
  in
  Float.sqrt
    (_daily_variance grid instrument.own_annual
    +. List.sum (module Float) instrument.loadings ~f:factor_variance)

(* Scales the own shocks, alone in [shocks] so far, and returns their variance.
   The variance recursion runs on the unscaled ones, so it is not disturbed. *)
let _scale_own ~shocks ~by variance =
  Array.map_inplace shocks ~f:(fun shock -> shock *. by);
  variance *. by *. by

let _scale_volume volume ~by =
  Int.max 1 (Float.iround_nearest_exn (Float.of_int volume *. by))

let _simulate grid instrument =
  let index = instrument.stream_index in
  let days = List.length grid.dates in
  let rng stream = _rng ~seed:grid.seed stream index in
  let own = _source grid Own index ~annual:instrument.own_annual in
  let drifts = _drifts_of grid.config ~seed:grid.seed ~days instrument in
  let extremes =
    Option.some_if grid.config.calendar.continuous_extremes (rng Extremes)
  in
  let volume =
    Fair_day.volume grid.config.volume ~rng:(rng Volume)
      ~log_level:
        (Float.log (instrument.start_dollars /. instrument.start_price))
      ~long_run_sd:(_long_run_sd grid instrument)
  in
  let shocks = Array.create ~len:(Array.length grid.shares) 0.0 in
  let log_price = ref (Float.log instrument.start_price) in
  List.mapi grid.dates ~f:(fun day date ->
      let change = Fair_winners.change instrument.window date in
      let own_variance =
        Fair_shock.next_day own ~into:shocks ~pos:0
        |> _scale_own ~shocks ~by:change.own_volatility
      in
      let variance =
        List.fold instrument.loadings ~init:own_variance
          ~f:(_add_factor ~day ~shocks)
      in
      let today : Fair_day.t =
        { shocks; variance; drift = drifts.(day) +. change.drift }
      in
      let log_bar : Fair_day.log_bar =
        Fair_day.walk ~shares:grid.shares ~extremes ~from:!log_price today
      in
      log_price := log_bar.close;
      let volume = _scale_volume (volume today) ~by:change.volume in
      Fair_day.bar ~date ~volume log_bar)

(* --- The market ----------------------------------------------------------- *)

let _uniform rng low high =
  low +. ((high -. low) *. Stdlib.Random.State.float rng 1.0)

let _log_uniform rng low high =
  Float.exp (_uniform rng (Float.log low) (Float.log high))

let _stock grid ~market ~sectors ~window number =
  let { Fair_market_config.stocks; volatility; volume; _ } = grid.config in
  let rng = _rng ~seed:grid.seed Traits number in
  let sector, factor =
    sectors.(Stdlib.Random.State.int rng (Array.length sectors))
  in
  let beta = _uniform rng stocks.beta_min stocks.beta_max in
  let own_annual =
    _uniform rng volatility.own_annual_min volatility.own_annual_max
  in
  let start_price =
    _log_uniform rng stocks.start_price_min stocks.start_price_max
  in
  {
    stream_index = number;
    symbol = sprintf "%s%04d" stocks.symbol_prefix number;
    role = Stock { sector };
    market_beta = beta;
    loadings = [ (beta, market); (1.0, factor) ];
    own_annual;
    start_price;
    start_dollars =
      _log_uniform rng volume.start_dollars_min volume.start_dollars_max;
    window;
  }

(* An index or fund: same start price, and the top of the volume range. *)
let _context_instrument grid ~stream_index ~symbol ~role ~market_beta ~loadings
    ~own_annual =
  {
    stream_index;
    symbol;
    role;
    market_beta;
    loadings;
    own_annual;
    start_price = grid.config.context.index_start_price;
    start_dollars = grid.config.volume.start_dollars_max;
    window = None;
  }

let _context_instruments grid ~market ~sectors =
  let context = grid.config.context in
  let index =
    _context_instrument grid ~stream_index:(-1) ~symbol:context.index_symbol
      ~role:Index ~market_beta:1.0
      ~loadings:[ (1.0, market) ]
      ~own_annual:0.0
  in
  let etf position ((symbol, _), (sector, factor)) =
    _context_instrument grid ~stream_index:(-2 - position) ~symbol
      ~role:(Sector_etf { sector })
      ~market_beta:1.0
      ~loadings:[ (1.0, market); (1.0, factor) ]
      ~own_annual:0.0
  in
  let global position symbol =
    _context_instrument grid
      ~stream_index:(-2 - Array.length sectors - position)
      ~symbol ~role:Global_index ~market_beta:context.global_beta
      ~loadings:[ (context.global_beta, market) ]
      ~own_annual:context.global_own_annual
  in
  if context.write_context_series then
    let funds = List.zip_exn context.sector_etfs (Array.to_list sectors) in
    (index :: List.mapi funds ~f:etf)
    @ List.mapi context.global_indices ~f:global
  else [ index ]

(* The window of each stock, in stock order. *)
let _windows grid =
  let { Fair_market_config.winners; stocks; _ } = grid.config in
  if winners.enabled then
    let rng = _rng ~seed:grid.seed Winners 0 in
    Fair_winners.draw winners ~rng ~stock_count:stocks.count
    |> Array.map ~f:Option.some
  else Array.create ~len:stocks.count None

let _instruments grid =
  let days = List.length grid.dates in
  let factor stream index ~annual =
    Fair_shock.record (_source grid stream index ~annual) ~days
  in
  let volatility = grid.config.volatility in
  let market = factor Market 0 ~annual:volatility.market_annual in
  let sectors =
    Array.of_list_mapi grid.config.context.sector_etfs
      ~f:(fun index (_, sector) ->
        (sector, factor Sector index ~annual:volatility.sector_annual))
  in
  let windows = _windows grid in
  let stock number =
    _stock grid ~market ~sectors ~window:windows.(number) (number + 1)
  in
  _context_instruments grid ~market ~sectors
  @ List.init grid.config.stocks.count ~f:stock

let _grid (config : Fair_market_config.t) ~seed =
  let calendar = config.calendar in
  let shares =
    Fair_shock.step_shares ~intraday_steps:calendar.intraday_steps
      ~overnight_share:calendar.overnight_variance_share
  in
  { config; seed; dates = weekdays calendar; shares }

let _series grid (instrument : instrument) =
  {
    symbol = instrument.symbol;
    role = instrument.role;
    bars = _simulate grid instrument;
    window = instrument.window;
  }

let generate config ~seed ~f =
  Result.map (Fair_market_config.validate config) ~f:(fun () ->
      let grid = _grid config ~seed in
      List.iter (_instruments grid) ~f:(fun i -> f (_series grid i)))
