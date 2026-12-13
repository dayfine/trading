(** Aspect G of the strategy profile: big-winner capture
    ([dev/plans/big-winner-capture-2026-12-12.md]). Pure.

    The reference set is a fixed, run-independent list of big-winner
    {e episodes} from a [monster_scan] breakout CSV. A trade {e matches} an
    episode when the symbols are equal and the trade's holding period
    [[entry_date, exit_date]] overlaps the episode window [[breakout, peak]]
    (both ends inclusive, so a trade exiting on the breakout week matches).
    Renamed tickers do not match.

    Per cell this gives G1-G5; across cells, Jaccard overlaps of the
    caught-episode sets tell whether an arm caught {e different} winners or
    {e more} of them than a reference arm. *)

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
}

val default_config : config
(** [min_run_pct] 100, [held_through_share] 0.5, [winner_pct] 100, [n_listed]
    10. *)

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
  caught : episode list;  (** Per-ticker; emptied by {!strip_tickers}. *)
}
[@@deriving sexp]

val cell_capture : config -> episode list -> Profile_types.cell -> cell_capture
(** G1-G5 for one cell against the episode list. *)

(** {1 Across seeds and arms} *)

val jaccard : episode list -> episode list -> float option
(** [|A ∩ B| / |A ∪ B|] over episodes as sets; [None] when both are empty (two
    empty sets say nothing about agreement). *)

(** How an arm's capture relates to the reference's (the plan's reading rule).
    Not a verdict: it says where an end-value gap came from. *)
type reading =
  | Redraw
      (** G1 within one seed-SD and Jaccard vs reference no lower than the lower
          of the two seed baselines. *)
  | Changes_capture  (** G1 differs by more than one seed-SD. *)
  | Different_winners
      (** G1 within one seed-SD but Jaccard below both seed baselines' lower. *)
  | Undetermined  (** A seed SD, baseline or paired Jaccard is undefined. *)
[@@deriving sexp, equal]

type vs_reference = {
  reference : string;
  n_pairs : int;  (** Seeds present in both arms. *)
  jaccard_vs_ref : float option;  (** Mean over paired seeds. *)
  mean_only_arm : float option;  (** Episodes caught by the arm only. *)
  mean_only_ref : float option;
  reading : reading;
  arm_only_top : episode list;
      (** Caught in some seed of the arm and no seed of the reference, largest
          run first, at most [n_listed]; emptied by {!strip_tickers}. *)
  ref_only_top : episode list;  (** The converse. *)
}
[@@deriving sexp]

type arm_capture = {
  arm : string;
  n_cells : int;
  mean_catch_rate : float option;  (** Mean G1 over seeds. *)
  sd_catch_rate : float option;  (** Sample SD of G1 over seeds. *)
  seed_jaccard : float option;
      (** Mean pairwise Jaccard of caught sets across the arm's seeds: how much
          the caught set moves on path noise alone. *)
  vs_reference : vs_reference option;
      (** [None] for the reference arm itself or without a reference. *)
}
[@@deriving sexp]

type capture = {
  n_episodes : int;
  min_run_pct : float;
  held_through_share : float;  (** G2 threshold, echoed for the card. *)
  winner_pct : float;  (** G5 threshold, echoed for the card. *)
  cells : cell_capture list;
  arms : arm_capture list;  (** In order of first appearance. *)
}
[@@deriving sexp]
(** The whole aspect G, written to [capture.sexp]. *)

val capture :
  config ->
  reference:string option ->
  episode list ->
  Profile_types.cell list ->
  capture
(** Every cell's {!cell_capture} plus one {!arm_capture} per arm. The reading
    compares the arms' mean G1 against the larger of the two seed SDs. *)

val strip_tickers : capture -> capture
(** Empties every per-ticker list ([caught], [arm_only_top], [ref_only_top]). *)
