(** A complete market of fair games: no rule that uses only past data can expect
    to gain in it.

    {1 Model}

    Every series is a beta on the market factor, plus its sector factor, plus
    its own shock. In each step, overnight or intraday, the log price moves by

    {v shocks - variance / 2 + drift v}

    where [variance] is the total variance of the shocks in that step, fixed
    before the day begins (see {!Fair_shock}). For a normal shock this makes the
    expected gross return of the step exactly 1 when [drift] is 0. Drift is 0
    unless the trend switch, the index drift or the planted winners are on.

    Open, high, low and close are read from that one path. The path itself is
    never rounded; only the reported prices are, to 4 decimals, so rounding does
    not accumulate.

    Volume depends on the size of the day's shock and not on its sign. The shock
    is taken before the [- variance / 2] correction, whose sign would otherwise
    leak in.

    {1 Index drift}

    [index_annual_drift] is a drift of the market factor: every series gets its
    beta times it, spread evenly over the year's days. No random draw depends on
    it. It is the log of the {i expected} yearly growth; the typical log change
    is lower by half the series' variance.

    {1 Trend switch}

    When on, each stock (not the index, funds or foreign indices) moves through
    up, flat and down drift regimes of random length. The regimes have their own
    random stream, so the shocks and volumes equal those of the no-trend market
    with the same seed.

    {1 Planted winners}

    When on, some stocks get one advance each at a known date; see
    {!Fair_winners}. They have their own random stream, so every other series,
    placebo stocks included, equals that of the same market without winners. *)

type role =
  | Stock of { sector : string }
  | Index
  | Sector_etf of { sector : string }
  | Global_index
[@@deriving show, eq]

type series = {
  symbol : string;
  role : role;
  bars : Types.Daily_price.t list;  (** Oldest first. *)
  window : Fair_winners.window option;
      (** Every stock's planted or placebo window when the winners are on. *)
}

val weekdays : Fair_market_config.calendar -> Core.Date.t list
(** The dates that get a bar. *)

val generate :
  Fair_market_config.t ->
  seed:int ->
  f:(series -> unit) ->
  (unit, Status.t) Result.t
(** Generates the market of [seed] and hands each series to [f] as soon as it is
    done: the index, then the funds and foreign indices, then the stocks. Only
    the shared factors and the current series are held in memory. The output
    depends only on the config and the seed. *)
