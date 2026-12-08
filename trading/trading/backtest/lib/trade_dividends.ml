open Core
module Dividend_crediting = Trading_simulation_dividends.Dividend_crediting

type t = {
  load : string -> Corporate_actions.dividend list Status.status_or;
  start_date : Date.t;
  max_price_fraction : float;
  price : string -> Date.t -> float option;
  cache : Corporate_actions.dividend list String.Table.t;
}

let create ?(max_price_fraction = Dividend_crediting.default_max_price_fraction)
    ?(price = fun _ _ -> None) ~load ~start_date () =
  {
    load;
    start_date;
    max_price_fraction;
    price;
    cache = String.Table.create ();
  }

(* Lookback for the last close at or before an ex-date: covers weekends and
   holiday runs; an older mark is treated as absent (no rejection). *)
let _price_lookback_days = 10

let csv_close_on_or_before ~data_dir symbol date =
  match Csv.Csv_storage.create ~data_dir symbol with
  | Error _ -> None
  | Ok storage -> (
      match
        Csv.Csv_storage.get storage
          ~start_date:(Date.add_days date (-_price_lookback_days))
          ~end_date:date ()
      with
      | Ok bars ->
          List.last bars
          |> Option.map ~f:(fun (b : Types.Daily_price.t) -> b.close_price)
      | Error _ -> None)

let _dividends_for t symbol =
  Hashtbl.find_or_add t.cache symbol ~default:(fun () ->
      match t.load symbol with Ok divs -> divs | Error _ -> [])

let _held_through (trade : Trading_simulation.Metrics.trade_metrics) ~start_date
    (div : Corporate_actions.dividend) =
  Date.( > ) div.ex_date trade.entry_date
  && Date.( <= ) div.ex_date trade.exit_date
  && Date.( >= ) div.ex_date start_date

(* Per-share amount of one row: [0.0] when absent or implausible against the
   symbol's mark at the ex-date (the same predicate the simulator applied). *)
let _row_amount t ~symbol (d : Corporate_actions.dividend) =
  match d.unadjusted_amount with
  | None -> 0.0
  | Some amount ->
      let mark = t.price symbol d.ex_date in
      if
        Dividend_crediting.implausible ~max_price_fraction:t.max_price_fraction
          ~mark amount
      then 0.0
      else amount

let received t (trade : Trading_simulation.Metrics.trade_metrics) =
  let per_share =
    _dividends_for t trade.symbol
    |> List.filter ~f:(_held_through trade ~start_date:t.start_date)
    |> List.sum (module Float) ~f:(_row_amount t ~symbol:trade.symbol)
  in
  let sign =
    match trade.side with Trading_base.Types.Buy -> 1.0 | Sell -> -1.0
  in
  (* No dividend is exactly [0.0], never [-0.0]: a short's [-1 * 0] would print
     as ["-0.00"] in [trades.csv]. *)
  if Float.equal per_share 0.0 then 0.0 else sign *. per_share *. trade.quantity
