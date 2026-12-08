open Core
open Result.Let_syntax
module Portfolio = Trading_portfolio.Portfolio
module Calculations = Trading_portfolio.Calculations

type loader = string -> Corporate_actions.dividend list Status.status_or

type totals = {
  long_income : float;
  short_paid : float;
  skipped_no_amount : int;
  skipped_implausible : int; [@sexp.default 0]
  missing_files : int;
}
[@@deriving show, eq, sexp]

type t = {
  load : loader;
  max_price_fraction : float;
  cache : Corporate_actions.dividend list String.Table.t;
  mutable credited_through : Date.t;
  mutable totals : totals;
}

let _zero_totals =
  {
    long_income = 0.0;
    short_paid = 0.0;
    skipped_no_amount = 0;
    skipped_implausible = 0;
    missing_files = 0;
  }

(* [credited_through] starts the day before [start_date], so the first step on
   or after [start_date] covers ex-dates from [start_date] on. *)
let default_max_price_fraction = 0.5

let create ?(max_price_fraction = default_max_price_fraction) ~load ~start_date
    () =
  {
    load;
    max_price_fraction;
    cache = String.Table.create ();
    credited_through = Date.add_days start_date (-1);
    totals = _zero_totals;
  }

let of_data_dir ?max_price_fraction ~data_dir ~start_date () =
  create ?max_price_fraction
    ~load:(Corporate_actions.read_dividends ~data_dir)
    ~start_date ()

let totals t = t.totals

let _count_missing_file t =
  t.totals <- { t.totals with missing_files = t.totals.missing_files + 1 }

let _dividends_for t symbol =
  match Hashtbl.find t.cache symbol with
  | Some divs -> Ok divs
  | None ->
      let%map divs =
        match t.load symbol with
        | Ok divs -> Ok divs
        | Error { Status.code = NotFound; _ } ->
            _count_missing_file t;
            Ok []
        | Error e -> Error e
      in
      Hashtbl.set t.cache ~key:symbol ~data:divs;
      divs

(* #3790: an amount above [max_price_fraction] of the symbol's mark is a corrupt
   vendor row. No mark, a non-positive mark or a non-positive fraction (check
   off) never rejects. *)
let implausible ~max_price_fraction ~mark amount =
  match mark with
  | Some price when Float.(max_price_fraction > 0.0 && price > 0.0) ->
      Float.(amount > max_price_fraction *. price)
  | _ -> false

(* Cash change of one dividend event on a position of signed [qty]: positive
   for a long (income), negative for a short (payment). [None] and implausible
   amounts are skipped and counted, never filled from [adjusted_amount]. *)
let _event_cash t ~qty ~mark (div : Corporate_actions.dividend) =
  match div.unadjusted_amount with
  | None ->
      t.totals <-
        { t.totals with skipped_no_amount = t.totals.skipped_no_amount + 1 };
      0.0
  | Some amount
    when implausible ~max_price_fraction:t.max_price_fraction ~mark amount ->
      t.totals <-
        { t.totals with skipped_implausible = t.totals.skipped_implausible + 1 };
      0.0
  | Some amount ->
      let cash = qty *. amount in
      if Float.(qty > 0.0) then
        t.totals <- { t.totals with long_income = t.totals.long_income +. cash }
      else
        t.totals <- { t.totals with short_paid = t.totals.short_paid -. cash };
      cash

let _in_window ~from_ ~to_ (div : Corporate_actions.dividend) =
  Date.( > ) div.ex_date from_ && Date.( <= ) div.ex_date to_

let _position_cash t ~price ~from_ ~to_
    (position : Trading_portfolio.Types.portfolio_position) =
  let qty = Calculations.position_quantity position in
  if Float.(qty = 0.0) then Ok 0.0
  else
    let%map divs = _dividends_for t position.symbol in
    let mark = price position.symbol in
    List.filter divs ~f:(_in_window ~from_ ~to_)
    |> List.sum (module Float) ~f:(_event_cash t ~qty ~mark)

let _credit t ~date ~price (portfolio : Portfolio.t) =
  let from_ = t.credited_through in
  let%map changes =
    List.map portfolio.positions ~f:(_position_cash t ~price ~from_ ~to_:date)
    |> Result.all
  in
  t.credited_through <- date;
  {
    portfolio with
    current_cash =
      portfolio.current_cash +. List.sum (module Float) changes ~f:Fn.id;
  }

let step t ~date ?(price = fun _ -> None) portfolio =
  match t with
  | None -> Ok portfolio
  | Some t when Date.( <= ) date t.credited_through -> Ok portfolio
  | Some t -> _credit t ~date ~price portfolio

type snapshot = {
  cached_symbols : string list;
  credited_through : Date.t;
  totals : totals;
}
[@@deriving sexp]

let snapshot (t : t) =
  {
    cached_symbols = List.sort (Hashtbl.keys t.cache) ~compare:String.compare;
    credited_through = t.credited_through;
    totals = t.totals;
  }

(* Reload without [_dividends_for]'s missing-file tally: the checkpointed
   [totals] already counted every miss once. *)
let _reload t symbol =
  match t.load symbol with
  | Ok divs -> Ok divs
  | Error { Status.code = NotFound; _ } -> Ok []
  | Error e -> Error e

let restore (t : t) (s : snapshot) =
  Hashtbl.clear t.cache;
  let%map () =
    List.fold s.cached_symbols ~init:(Ok ()) ~f:(fun acc symbol ->
        let%bind () = acc in
        let%map divs = _reload t symbol in
        Hashtbl.set t.cache ~key:symbol ~data:divs)
  in
  t.credited_through <- s.credited_through;
  t.totals <- s.totals
