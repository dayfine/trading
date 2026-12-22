(** Command-line parsing for [public_picks_summary]. *)

type t = {
  pick_path : string;
  config_path : string option;
      (** [-config-path]: the overrides file named in the summary header. *)
  overrides : string option;
      (** [-overrides]: the (layered) overrides file the picks were generated
          with; absent means the default config. *)
}
[@@deriving eq, show]

val parse : string list -> (t, string) result
(** [parse args] reads [<pick-file>] followed by [-config-path PATH] and
    [-overrides PATH] in either order, each at most once. [Error msg] on a
    missing pick file, an unknown or repeated flag, or a flag without a value.
*)
