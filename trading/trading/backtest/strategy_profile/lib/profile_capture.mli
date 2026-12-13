(** Aspect G of the strategy profile: big-winner capture
    ([dev/plans/big-winner-capture-2026-12-12.md]). Pure.

    The reference set is a fixed, run-independent list of big-winner
    {e episodes} from a [monster_scan] breakout CSV. A trade {e matches} an
    episode when the symbols are equal and the trade's holding period
    [[entry_date, exit_date]] overlaps the episode window [[breakout, peak]]
    (both ends inclusive, so a trade exiting on the breakout week matches).
    Renamed tickers do not match.

    Per cell this gives G1-G5; {!Profile_capture_compare} compares the
    caught-episode sets across seeds and arms. *)

open Core

type episode = {
  symbol : string;
  breakout : Date.t;  (** The breakout row's [week_date]. *)
  peak : Date.t;  (** [breakout + 7 * weeks_to_max] days. *)
  run_pct : float;  (** [fwd_run_pct]: 100 = doubled. *)
}
[@@deriving sexp, compare, equal]
(** One big-winner episode; the window is [[breakout, peak]]. *)

type config = {
  min_run_pct : float;
      (** A breakout row is an episode when [fwd_run_pct >= min_run_pct]. *)
  held_through_share : float;
      (** G2: matching trades must cover at least this share of the window's
          days. *)
  winner_pct : float;  (** G5: a trade is a winner at [pnl_percent >=] this. *)
  n_listed : int;
      (** Episodes listed per arm as caught only by it (or only by the
          reference), largest run first. *)
  min_pairs : int;
      (** The paired capture test needs at least this many seeds present in both
          the arm and the reference. *)
  min_t : float;
      (** The paired test calls [Changes_capture] at
          [|mean d| / (sd d / sqrt n) >= min_t], [d] the per-seed difference in
          caught episodes. *)
}
[@@deriving sexp]

val default_config : config
(** [min_run_pct] 100, [held_through_share] 0.5, [winner_pct] 100, [n_listed]
    10, [min_pairs] 3, [min_t] 2.0. *)

(** {1 Episodes} *)

val dedupe : episode list -> episode list
(** One episode per symbol per up-leg: in breakout order per symbol, an episode
    whose [breakout] falls inside an earlier {e kept} episode's window is
    dropped. Result sorted by symbol, then breakout. *)

val parse_episodes_csv : min_run_pct:float -> string list -> episode list
(** [parse_episodes_csv ~min_run_pct lines] reads a [monster_scan] breakout CSV
    by header name ([symbol], [week_date], [fwd_run_pct], [weeks_to_max]; other
    columns ignored), keeps rows with [fwd_run_pct >= min_run_pct], and
    {!dedupe}s them. Raises on a missing column or an unparsable value. *)

val matches : episode -> Profile_types.trade -> bool
(** Equal symbol and overlapping (inclusive) date ranges. *)

(** {1 Per cell} *)

type metrics = {
  catch_rate_pct : float option;
      (** G1: % of episodes with at least one matching trade. *)
  held_through_pct : float option;
      (** G2: % of episodes whose window days are covered by matching trades for
          at least [held_through_share]. *)
  kept_share : float option;
      (** G3: median over caught episodes of the summed [ln(1 + pnl %)] of the
          matching trades over [ln(1 + run %)]. *)
  pnl_from_list_pct : float option;
      (** G4: % of realized pnl from trades matching any episode; [None] when
          the total is not positive. *)
  n_off_list_winners : int;
      (** G5: trades at [>= winner_pct] matching no episode. *)
}
[@@deriving sexp]
(** G1 and G2 are [None] when there are no episodes; G3 when none was caught. *)

type cell_capture = {
  arm : string;
  seed : string;
  n_caught : int;
  metrics : metrics;
  caught : episode list;
      (** Per-ticker; emptied by {!Profile_capture_compare.strip_tickers}. *)
}
[@@deriving sexp]

val cell_capture : config -> episode list -> Profile_types.cell -> cell_capture
(** G1-G5 for one cell against the episode list. *)
