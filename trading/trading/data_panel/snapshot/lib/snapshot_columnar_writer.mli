(** Writer half of the columnar snapshot format. Callers use
    {!Snapshot_columnar.write}, which re-exports {!write}; the on-disk layout is
    documented there. *)

val write : path:string -> Snapshot.t list -> unit Status.status_or
(** See {!Snapshot_columnar.write}. *)
