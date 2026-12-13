(** Render a {!Profile_types.profile} as a one-page markdown card.

    One section per aspect (A-F); {!Profile_card_capture} appends the optional
    section G. Arms are columns, in order of first appearance; when an arm has
    several cells (seeds), each number is the median across them. Tickers appear
    only in aspect C's top-trade list, and {!strip_tickers} removes that list
    for public-repo output. *)

val strip_tickers : Profile_types.profile -> Profile_types.profile
(** Empties every cell's [tail.top_trades], the only per-ticker data. *)

val render : Profile_types.profile -> string
(** The markdown card. Top trades are listed per cell when present. *)

(** {1 Table helpers for other card sections} *)

(** How a value is printed: percent, 2-decimal ratio, 4-decimal coefficient,
    integer count, or signed 3-decimal log. *)
type fmt = Pct | Ratio | Coef | Count | Log

type 'a row
(** One table line: a label, a format, and the value read from one cell. *)

val row : string -> fmt -> ('a -> float option) -> 'a row

val format : fmt -> float option -> string
(** [None] prints as [n/a]. *)

val arm_table :
  arms:string list -> cells_of:(string -> 'a list) -> 'a row list -> string
(** A markdown table with one column per arm; each value is the median of the
    row's getter over [cells_of arm]. *)

val section : string -> string -> string
(** [section title body] is a [## title] section. *)
