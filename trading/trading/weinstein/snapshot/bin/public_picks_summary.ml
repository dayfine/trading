(** [public_picks_summary] CLI — print the price-free public summary of one
    weekly snapshot ({!Public_summary.render}) to stdout.

    Usage:
    [public_picks_summary <pick-file> [-overrides PATH] [-config-path PATH]]
    (flags in either order)

    [-config-path] names the overrides file the record was generated with, for
    the summary's header line (default {!Public_summary.default_config_path}).
    Exits [1] when the snapshot cannot be read or has the wrong schema version,
    [2] on a usage error. *)

open Core
open Weinstein_snapshot

let _usage () =
  eprintf
    "Usage: public_picks_summary <pick-file> [-overrides PATH] [-config-path \
     PATH] (flags in either order)\n";
  exit 2

let _run (args : Public_summary_args.t) =
  match Snapshot_reader.read_from_file args.pick_path with
  | Ok snap ->
      let shorts_enabled =
        Snapshot_config_overrides.Config_overrides_loader.enable_short_side
          ?overrides_path:args.overrides ()
      in
      print_string
        (Public_summary.render ?config_path:args.config_path ~shorts_enabled
           snap)
  | Error err ->
      eprintf "Failed to read snapshot %s: %s\n" args.pick_path
        (Status.show err);
      exit 1

let () =
  match
    Sys.get_argv () |> Array.to_list |> List.tl_exn |> Public_summary_args.parse
  with
  | Ok args -> _run args
  | Error _ -> _usage ()
