open Core

let title = "Standing tickets from earlier weeks"

let columns =
  [ "Symbol"; "Placed"; "Weeks standing"; "Entry"; "Stop"; "Shares" ]

let symbol_label (s : Weekly_snapshot.standing_ticket) =
  if String.equal s.ticket_side "long" then s.symbol
  else Printf.sprintf "%s (%s)" s.symbol s.ticket_side

let cells (s : Weekly_snapshot.standing_ticket) =
  [
    symbol_label s;
    Date.to_string s.placed;
    Int.to_string s.weeks_standing;
    Printf.sprintf "$%.2f" s.entry;
    Printf.sprintf "$%.2f" s.stop;
    (if s.shares > 0 then Int.to_string s.shares else "unsized");
  ]
