(** Render a {!Profile_types.profile} as a one-page markdown card.

    One section per aspect (A-F). Arms are columns, in order of first
    appearance; when an arm has several cells (seeds), each number is the median
    across them. Tickers appear only in aspect C's top-trade list, and
    {!strip_tickers} removes that list for public-repo output. *)

val strip_tickers : Profile_types.profile -> Profile_types.profile
(** Empties every cell's [tail.top_trades], the only per-ticker data. *)

val render : Profile_types.profile -> string
(** The markdown card. Top trades are listed per cell when present. *)
