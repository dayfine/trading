(** The [generate_weekly_snapshot] watchlist flags (issue #3850):
    [--prior-records-dir] and [--watchlist-weeks], and the step that attaches
    the watchlist built from them to a freshly generated snapshot. *)

open Weinstein_snapshot

type t
(** Where the earlier Fridays' records sit, and how many weeks back to follow
    them. *)

val param : t Command.Param.t
(** The two command-line flags. *)

val attach :
  Weinstein_snapshot_gen.Weekly_snapshot_generator.inputs ->
  t ->
  Weekly_snapshot.t ->
  Weekly_snapshot.t
(** [attach inputs flags snapshot] is [snapshot] unchanged when no
    [--prior-records-dir] was given; otherwise it carries the watchlist of the
    names the earlier records listed or skipped, followed to [inputs.as_of] with
    the generator's own bar reader and stage classification. A prior record that
    does not parse is reported on stderr and skipped. *)
