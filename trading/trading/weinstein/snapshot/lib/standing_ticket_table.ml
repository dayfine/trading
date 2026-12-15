open Core

let title = "Standing tickets from earlier weeks"

let columns =
  [ "Symbol"; "Placed"; "Weeks standing"; "Entry"; "Stop"; "Shares" ]

let cells (s : Weekly_snapshot.standing_ticket) =
  [
    s.symbol;
    Date.to_string s.placed;
    Int.to_string s.weeks_standing;
    Printf.sprintf "$%.2f" s.entry;
    Printf.sprintf "$%.2f" s.stop;
    Int.to_string s.shares;
  ]
