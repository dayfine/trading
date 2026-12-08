(** Cash dividends on held positions (issue #3137, part 2).

    The simulator marks positions at raw closes, so a run without this module
    is price-only: a held long never receives its dividends and a short never
    pays them. Armed, each simulated step credits (long) or charges (short) the
    cash dividends whose ex-date fell since the previous step.

    {b Source.} The vendor's recorded dividends, read per symbol from
    [<data_dir>/.../<SYM>/dividends.csv] ({!Corporate_actions.read_dividends}),
    not inferred from the adjusted/raw close ratio. Special dividends are
    ordinary rows and are credited like any other.

    {b Amount.} Only [unadjusted_amount] — the cash paid per share held on the
    ex-date — because positions are held at raw (unadjusted) prices and share
    counts. A row whose [unadjusted_amount] is [None] is {e skipped and
    counted}; it is never replaced by [adjusted_amount], which is restated for
    later splits and would mis-credit any position held across a split.

    {b Ex-date convention.} The pay date is not in the data, so cash moves on
    the ex-date. A position earns a dividend iff it is held when the step for
    the ex-date starts — i.e. it was held at the prior close, the economic
    record condition. A buy that fills on the ex-date itself gets nothing; a
    sale that fills on the ex-date still gets it. The credit for step [date]
    covers every ex-date in [(previous credited step, date]], so an ex-date on
    a day without a step (a skipped weekend or holiday) is credited on the next
    step.

    {b Sign.} Long: [cash += quantity * amount]. Short: [cash -= |quantity| *
    amount] (the borrower owes the lender the dividend).

    {b Window.} Only ex-dates on or after [start_date] (the measurement-window
    start) are credited; warmup earns and pays nothing, mirroring
    [Cash_yield.Accrual].

    {b Implausible amounts (#3790).} A vendor row can be corrupt: AKR
    [2005-06-28,12700.23529,0.173] (raw close 18.42) or HNZ
    [2006-03-22,30.,0.3] (cents as dollars). An event whose [unadjusted_amount]
    exceeds [max_price_fraction] of the symbol's current mark (the [price]
    passed to {!step}: the simulator's last raw close, i.e. the cum-dividend
    close) is {e skipped and counted} in [skipped_implausible]. A real special
    above the cap is then under-credited, a bounded and conservative error,
    where a corrupt row credited is unbounded. No mark, or a non-positive
    fraction, disables the check for that event.

    {b Missing data.} A held symbol with no [dividends.csv] is treated as paying
    no dividends and counted once in [missing_files], so a coverage gap is
    visible rather than silent. A malformed file fails the step. *)

open Core

type loader = string -> Corporate_actions.dividend list Status.status_or
(** Reads one symbol's dividends; [NotFound] means "no file". *)

type t
(** Per-run state: the loader, a per-symbol cache, the last credited date and
    the running totals. One value per run; mutated by {!step}. *)

val default_max_price_fraction : float
(** [0.5]: the default cap on [unadjusted_amount /. mark]. Real large specials
    in the store sit at or below 0.31 of the prior close (AD 2025-08-20 $23 on
    $76, CHH 2012-08-24 $10.41 on $43.22); the corrupt AKR / HNZ rows sit at
    0.71 and above. *)

val implausible : max_price_fraction:float -> mark:float option -> float -> bool
(** [implausible ~max_price_fraction ~mark amount] is the corrupt-row predicate
    (#3790): [amount > max_price_fraction * mark]. No mark, a non-positive mark
    or a non-positive [max_price_fraction] never rejects. Shared with the
    [trades.csv] report column so it agrees with what was credited (#3799). *)

val create :
  ?max_price_fraction:float -> load:loader -> start_date:Date.t -> unit -> t
(** Fresh state. [max_price_fraction] (default {!default_max_price_fraction};
    [<= 0.0] disables the check) is the implausible-amount cap. [load] is called
    at most once per symbol (results, including [NotFound], are cached). *)

val of_data_dir :
  ?max_price_fraction:float ->
  data_dir:Fpath.t ->
  start_date:Date.t ->
  unit ->
  t
(** {!create} with {!Corporate_actions.read_dividends} on [data_dir] (the
    [TRADING_DATA_DIR] store, not the snapshot warehouse). *)

val step :
  t option ->
  date:Date.t ->
  ?price:(string -> float option) ->
  Trading_portfolio.Portfolio.t ->
  Trading_portfolio.Portfolio.t Status.status_or
(** Credit / charge every held position for the ex-dates in
    [(last credited date, date]] (never before [start_date]). [None], or a
    [date] already covered, returns the portfolio unchanged. [Error] when a
    dividend file cannot be read for a reason other than [NotFound]. [price]
    gives a held symbol's current mark for the implausible-amount check
    (default: no mark for any symbol, so no event is rejected). *)

type totals = {
  long_income : float;  (** Dollars received by long positions. *)
  short_paid : float;  (** Dollars paid by short positions ([>= 0]). *)
  skipped_no_amount : int;
      (** Held-position dividend events skipped because [unadjusted_amount] was
          [None]. *)
  skipped_implausible : int; [@sexp.default 0]
      (** Held-position dividend events skipped because [unadjusted_amount]
          exceeded [max_price_fraction] of the mark (#3790). Reads as [0] from a
          checkpoint written before the field existed. *)
  missing_files : int;  (** Distinct held symbols that had no [dividends.csv]. *)
}
[@@deriving show, eq, sexp]
(** Running totals of one run. *)

val totals : t -> totals
(** Totals credited so far. *)

type snapshot = {
  cached_symbols : string list;
  credited_through : Date.t;
  totals : totals;
}
[@@deriving sexp]
(** Run-carried state for a checkpoint (#3477): the symbols already loaded
    (sorted), the last credited date and the running totals. The cached dividend
    lists are re-read from the loader on {!restore}, not stored. *)

val snapshot : t -> snapshot
(** Capture the run-carried state. *)

val restore : t -> snapshot -> unit Status.status_or
(** Overwrite [t] in place with the snapshot, re-reading each cached symbol's
    dividends through the loader without counting a missing file again (the
    snapshot's [totals] already did). [Error] when a file cannot be read for a
    reason other than [NotFound]. *)
