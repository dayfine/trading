(** A generated market on disk, laid out as the backtest's data directory.

    {v
    <dir>/<F>/<L>/<SYMBOL>/data.csv        bars, in the CSV store's layout
    <dir>/universe.sexp                    the stocks, for a scenario's universe_path
    <dir>/warehouse_universe.sexp          every series, for build_snapshots
    <dir>/sectors.csv                      symbol,sector of the stocks
    <dir>/share_classes.sexp               one placeholder group (see below)
    <dir>/breadth/synthetic_advn.csv       advancing stocks a day
    <dir>/breadth/synthetic_decln.csv      declining stocks a day
    <dir>/breadth/synthetic_breadth_daily.csv
                                           share above the 150-day average,
                                           52-week highs and lows
    <dir>/market_config.sexp               the config and seed that made it
    <dir>/planted.csv                      only with planted winners: each stock's
                                           planted or placebo window
    v}

    [planted.csv] is for the reader of a finished run. No other file names it,
    and nothing the backtest loads may. See {!Fair_winners.truth_row}.

    The share-class file exists because the strategy's one-class-per-issuer rule
    refuses to start without a non-empty map. No generated stock is in it. *)

val write :
  dir:string -> Fair_market_config.t -> seed:int -> (unit, Status.t) Result.t
(** Generates one market and writes all the files above. [dir] is created if
    missing. It fails rather than mix two markets when [dir] already holds one.
*)

type stock = {
  symbol : string;
  opens : float array;
  highs : float array;
  lows : float array;
  closes : float array;
  volumes : float array;
}

type market = {
  index_closes : float array;
  stocks : stock list;  (** All series have one entry per date, same dates. *)
}

val load : dir:string -> (market, Status.t) Result.t
(** Reads the bars of the stocks and the index back from [dir]. Fails when a
    series is missing or its length differs from the index's. *)

val of_series : Fair_market.series list -> market
(** The same view of a market held in memory. Series other than stocks and the
    index are ignored. *)

type breadth_day = {
  counted : int;
  above_average : int;
  new_highs : int;
  new_lows : int;
  advances : int;
  declines : int;
}
[@@deriving show, eq]
(** One day of the breadth files. *)

val breadth : closes:float array list -> day:int -> breadth_day
(** Breadth on [day] (0-based) over the given close series. A stock counts only
    when it has 150 days up to [day], and is a new high (low) when its close is
    the highest (lowest) of the last 252. Advances and declines compare with the
    day before and are 0 on day 0. *)
