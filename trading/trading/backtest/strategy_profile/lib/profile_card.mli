(** Render a {!Profile_types.profile} as a one-page markdown card.

    One section per aspect (A-F), plus G (big-winner capture) when a
    {!Profile_capture.capture} is given. Arms are columns, in order of first
    appearance; when an arm has several cells (seeds), each number is the median
    across them. Tickers appear only in aspect C's top-trade list and aspect G's
    caught-only lists; {!strip_tickers} and {!Profile_capture.strip_tickers}
    remove them for public-repo output. *)

val strip_tickers : Profile_types.profile -> Profile_types.profile
(** Empties every cell's [tail.top_trades], the only per-ticker data. *)

val render : ?capture:Profile_capture.capture -> Profile_types.profile -> string
(** The markdown card. Top trades are listed per cell when present. Without
    [capture] the card is exactly the A-F card; with it, section G is appended
    after F and nothing before it changes. *)
