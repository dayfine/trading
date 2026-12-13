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
    arm. The reading compares the arms' mean G1 against the larger of the two
    seed SDs. *)

val strip_tickers : capture -> capture
(** Empties every per-ticker list ([caught], [arm_only_top], [ref_only_top]). *)
