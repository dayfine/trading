let title = "Screened, record would skip"
let columns = [ "Symbol"; "Side"; "Entry"; "Stop"; "Stop distance"; "Reason" ]

let cells (s : Weekly_snapshot.screened_skip) =
  [
    s.symbol;
    s.side;
    Printf.sprintf "$%.2f" s.entry;
    Printf.sprintf "$%.2f" s.stop;
    Printf.sprintf "%.1f%%" (s.stop_distance_pct *. 100.0);
    s.reason;
  ]
