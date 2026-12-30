open Core

type calendar = {
  start_date : Date.t;
  years : int;
  days_per_year : float;
  intraday_steps : int;
  overnight_variance_share : float;
  continuous_extremes : bool;
}
[@@deriving sexp, eq, show]

type volatility = {
  market_annual : float;
  sector_annual : float;
  own_annual_min : float;
  own_annual_max : float;
  garch_alpha : float;
  garch_beta : float;
}
[@@deriving sexp, eq, show]

type stocks = {
  count : int;
  symbol_prefix : string;
  beta_min : float;
  beta_max : float;
  start_price_min : float;
  start_price_max : float;
}
[@@deriving sexp, eq, show]

type volume = {
  start_dollars_min : float;
  start_dollars_max : float;
  move_sensitivity : float;
  noise_sd : float;
}
[@@deriving sexp, eq, show]

type trend = {
  enabled : bool;
  annual_drift : float;
  mean_duration_days : float;
}
[@@deriving sexp, eq, show]

type context = {
  index_symbol : string;
  index_start_price : float;
  sector_etfs : (string * string) list;
  global_indices : string list;
  global_beta : float;
  global_own_annual : float;
  write_context_series : bool;
}
[@@deriving sexp, eq, show]

type t = {
  calendar : calendar;
  volatility : volatility;
  stocks : stocks;
  volume : volume;
  trend : trend;
  context : context;
  index_annual_drift : float;
      [@sexp.default 0.0] [@sexp_drop_default Float.equal]
  winners : Fair_winners.config;
      [@sexp.default Fair_winners.default]
      [@sexp_drop_default Fair_winners.equal_config]
}
[@@deriving sexp, eq, show]

let _default_calendar =
  {
    start_date = Date.create_exn ~y:2010 ~m:Month.Jan ~d:1;
    years = 13;
    days_per_year = 261.0;
    intraday_steps = 78;
    overnight_variance_share = 0.25;
    continuous_extremes = false;
  }

let _default_volatility =
  {
    market_annual = 0.16;
    sector_annual = 0.10;
    own_annual_min = 0.20;
    own_annual_max = 0.70;
    garch_alpha = 0.06;
    garch_beta = 0.92;
  }

let _default_stocks =
  {
    count = 500;
    symbol_prefix = "NT";
    beta_min = 0.6;
    beta_max = 1.6;
    start_price_min = 8.0;
    start_price_max = 150.0;
  }

let _default_volume =
  {
    start_dollars_min = 2.0e6;
    start_dollars_max = 1.0e8;
    move_sensitivity = 0.35;
    noise_sd = 0.30;
  }

(* The SPDR funds and foreign indices the strategy looks up by symbol. *)
let _default_context =
  {
    index_symbol = "GSPC.INDX";
    index_start_price = 1000.0;
    sector_etfs =
      [
        ("XLK", "Information Technology");
        ("XLF", "Financials");
        ("XLE", "Energy");
        ("XLV", "Health Care");
        ("XLI", "Industrials");
        ("XLP", "Consumer Staples");
        ("XLY", "Consumer Discretionary");
        ("XLU", "Utilities");
        ("XLB", "Materials");
        ("XLRE", "Real Estate");
        ("XLC", "Communication Services");
      ];
    global_indices = [ "GDAXI.INDX"; "N225.INDX"; "ISF.LSE" ];
    global_beta = 0.7;
    global_own_annual = 0.12;
    write_context_series = true;
  }

let default =
  {
    calendar = _default_calendar;
    volatility = _default_volatility;
    stocks = _default_stocks;
    volume = _default_volume;
    trend = { enabled = false; annual_drift = 0.8; mean_duration_days = 500.0 };
    context = _default_context;
    index_annual_drift = 0.0;
    winners = Fair_winners.default;
  }

let with_trend t = { t with trend = { t.trend with enabled = true } }
let with_index_drift t annual = { t with index_annual_drift = annual }
let with_winners t = { t with winners = { t.winners with enabled = true } }

let last_date (calendar : calendar) =
  Date.add_days (Date.add_years calendar.start_date calendar.years) (-1)

let _require condition message =
  if condition then Ok () else Status.error_invalid_argument message

(* [low, high] is an ordered range of positive finite numbers. *)
let _positive_range name low high =
  _require
    Float.(low > 0.0 && low <= high && is_finite high)
    (name ^ ": need 0 < min <= max")

let _non_negative name x =
  _require Float.(is_finite x && x >= 0.0) (name ^ " must be >= 0")

let _validate_calendar (c : calendar) =
  let share = c.overnight_variance_share in
  [
    _require (c.years >= 1) "years must be >= 1";
    _require (c.intraday_steps >= 1) "intraday_steps must be >= 1";
    _positive_range "days_per_year" c.days_per_year c.days_per_year;
    _require
      Float.(share > 0.0 && share < 1.0)
      "overnight_variance_share must be in (0, 1)";
  ]

let _validate_volatility (v : volatility) =
  let shape : Garch.params =
    { omega = 1.0; alpha = v.garch_alpha; beta = v.garch_beta }
  in
  [
    _positive_range "market_annual" v.market_annual v.market_annual;
    _non_negative "sector_annual" v.sector_annual;
    _positive_range "own_annual" v.own_annual_min v.own_annual_max;
    Garch.validate shape;
  ]

let _validate_stocks (s : stocks) =
  [
    _require (s.count >= 1) "stock count must be >= 1";
    _require (not (String.is_empty s.symbol_prefix)) "symbol_prefix is empty";
    _positive_range "beta" s.beta_min s.beta_max;
    _positive_range "start_price" s.start_price_min s.start_price_max;
  ]

let _validate_rest t =
  [
    _positive_range "start_dollars" t.volume.start_dollars_min
      t.volume.start_dollars_max;
    _non_negative "move_sensitivity" t.volume.move_sensitivity;
    _non_negative "noise_sd" t.volume.noise_sd;
    _require
      (Float.is_finite t.index_annual_drift)
      "index_annual_drift must be finite";
    _non_negative "annual_drift" t.trend.annual_drift;
    _require
      Float.(t.trend.mean_duration_days >= 1.0)
      "mean_duration_days must be >= 1";
    _positive_range "index_start_price" t.context.index_start_price
      t.context.index_start_price;
    _non_negative "global_own_annual" t.context.global_own_annual;
    _require
      (not (List.is_empty t.context.sector_etfs))
      "sector_etfs must name at least one sector";
  ]

let _validate_winners t =
  [
    _require
      (not (t.trend.enabled && t.winners.enabled))
      "trend and winners cannot both be on";
    Fair_winners.validate t.winners ~calendar_start:t.calendar.start_date
      ~calendar_end:(last_date t.calendar) ~stock_count:t.stocks.count;
  ]

let validate t =
  _validate_calendar t.calendar
  @ _validate_volatility t.volatility
  @ _validate_stocks t.stocks @ _validate_rest t @ _validate_winners t
  |> Status.combine_status_list
