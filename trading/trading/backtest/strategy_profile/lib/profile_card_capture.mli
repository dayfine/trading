(** Section G (big-winner capture) of the strategy profile card
    ([dev/plans/big-winner-capture-2026-12-12.md]).

    Per-arm medians of G1-G5, the seed-baseline and vs-reference Jaccard table
    with its reading, and, unless stripped, the episodes caught by only one side
    of each arm-vs-reference pair. *)

val render :
  ?capture:Profile_capture_compare.capture -> Profile_types.profile -> string
(** [render ?capture p]: without [capture] this is exactly
    {!Profile_card.render} [p]; with it, section G is appended after F and
    nothing before it changes. *)
