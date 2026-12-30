(** Runs {!Symbol_change_detector} over a CSV price store (#3957). The choices
    are made in {!Symbol_change_candidates}; this module reads the files.

    The store is read twice, one file in memory at a time: once to find the
    changes, once to find candidate successors. Only tickers that belong to a
    candidate pair are then read again to be judged. Nothing is written to the
    store. *)

type result = {
  rows : Symbol_change_candidates.row list;
      (** One per change, by old ticker and change date. *)
  symbols_read : int;
  unreadable : string list;
      (** Tickers left out because their file is missing, cannot be parsed, or
          is not in strictly ascending date order. Each is also a warning on
          stderr. *)
}

val store_symbols : data_dir:Fpath.t -> string list
(** Every ticker with a [data.csv] at its {!Csv.Csv_storage} path, sorted. *)

val run :
  Symbol_change_candidates.Config.t ->
  data_dir:Fpath.t ->
  symbols:string list ->
  result
(** [run config ~data_dir ~symbols] scans [symbols]: both the old tickers and
    their successors are looked for among them. A ticker given twice is scanned
    once. *)
