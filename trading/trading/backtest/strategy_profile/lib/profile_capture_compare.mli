(** Big-winner capture across seeds and arms (aspect G,
    [dev/plans/big-winner-capture-2026-12-12.md]). Pure.

    Jaccard overlaps of the caught-episode sets
    ({!Profile_capture.cell_capture}) tell whether an arm caught {e different}
    winners or {e more} of them than a reference arm. *)

val jaccard :
  Profile_capture.episode list -> Profile_capture.episode list -> float option
(** [|A ∩ B| / |A ∪ B|] over episodes as sets; [None] when both are empty (two
    empty sets say nothing about agreement). *)

(** How an arm's capture relates to the reference's (the plan's reading rule).
    Not a verdict: it says where an end-value gap came from. *)
type reading =
  | Redraw
      (** The paired capture test does not fire and Jaccard vs reference is no
          lower than the lower of the two seed baselines. *)
  | Changes_capture
      (** The paired test fires: over seeds in both arms,
          [d = caught(arm) - caught(ref)] has
          [|mean d| / (sd d / sqrt n) >= min_t] with [n >= min_pairs]; with
          [sd d = 0], any non-zero mean. *)
  | Different_winners
      (** The paired test does not fire but Jaccard vs reference is below the
          lower seed baseline. *)
  | Undetermined
      (** Fewer than [min_pairs] paired seeds, or a seed baseline or paired
          Jaccard is undefined. *)
[@@deriving sexp, equal]

type paired_diff = {
  mean_diff : float;  (** Mean of [d]. *)
  sd_diff : float;  (** Sample SD of [d]. *)
  t_stat : float option;
      (** [mean d / (sd d / sqrt n)]; [None] at [sd d = 0]. *)
}
[@@deriving sexp]
(** Per paired seed, [d = n_caught(arm) - n_caught(reference)]. *)

type vs_reference = {
  reference : string;
  n_pairs : int;  (** Seeds present in both arms. *)
  caught_diff : paired_diff option;  (** [None] below 2 pairs. *)
  jaccard_vs_ref : float option;  (** Mean over paired seeds. *)
  mean_only_arm : float option;  (** Episodes caught by the arm only. *)
  mean_only_ref : float option;
  reading : reading;
  arm_only_top : Profile_capture.episode list;
      (** Caught in some seed of the arm and no seed of the reference, largest
          run first, at most [n_listed]; emptied by {!strip_tickers}. *)
  ref_only_top : Profile_capture.episode list;  (** The converse. *)
}
[@@deriving sexp]

type arm_capture = {
  arm : string;
  n_cells : int;
  mean_catch_rate : float option;  (** Mean G1 over seeds. *)
  mean_caught : float option;  (** Mean caught episodes over seeds. *)
  sd_caught : float option;  (** Sample SD of caught episodes over seeds. *)
  seed_jaccard : float option;
      (** Mean pairwise Jaccard of caught sets across the arm's seeds: how much
          the caught set moves on path noise alone. *)
  vs_reference : vs_reference option;
      (** [None] for the reference arm itself or without a reference. *)
}
[@@deriving sexp]

type capture = {
  n_episodes : int;
  config : Profile_capture.config;  (** Echoed for the card's notes. *)
  cells : Profile_capture.cell_capture list;
  arms : arm_capture list;  (** In order of first appearance. *)
}
[@@deriving sexp]
(** The whole aspect G, written to [capture.sexp]. *)

val capture :
  Profile_capture.config ->
  reference:string option ->
  Profile_capture.episode list ->
  Profile_types.cell list ->
  capture
(** Every cell's {!Profile_capture.cell_capture} plus one {!arm_capture} per
    arm. See {!reading} for the paired rule. *)

val strip_tickers : capture -> capture
(** Empties every per-ticker list ([caught], [arm_only_top], [ref_only_top]). *)
