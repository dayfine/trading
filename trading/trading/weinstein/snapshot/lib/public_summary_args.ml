open Core

type t = {
  pick_path : string;
  config_path : string option;
  overrides : string option;
}
[@@deriving eq, show]

let rec _flags acc = function
  | [] -> Ok acc
  | "-config-path" :: v :: rest when Option.is_none acc.config_path ->
      _flags { acc with config_path = Some v } rest
  | "-overrides" :: v :: rest when Option.is_none acc.overrides ->
      _flags { acc with overrides = Some v } rest
  | flag :: _ -> Error (sprintf "bad, repeated or valueless argument: %s" flag)

let parse = function
  | pick_path :: rest ->
      _flags { pick_path; config_path = None; overrides = None } rest
  | [] -> Error "missing <pick-file>"
