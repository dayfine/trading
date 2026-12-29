open Core

type kind = {
  name : string;
  count : int;
  multiple : float;
  advance_weeks : int;
  base_weeks : int;
  base_volatility_factor : float;
  start_log_jump : float;
  start_volume_factor : float;
}
[@@deriving sexp, eq, show]

type config = {
  enabled : bool;
  first_date : Date.t;
  last_date : Date.t;
  kinds : kind list;
}
[@@deriving sexp, eq, show]

let _plain_3x =
  {
    name = "plain-3x";
    count = 20;
    multiple = 3.0;
    advance_weeks = 52;
    base_weeks = 0;
    base_volatility_factor = 1.0;
    start_log_jump = 0.0;
    start_volume_factor = 1.0;
  }

let _plain_8x =
  { _plain_3x with name = "plain-8x"; multiple = 8.0; advance_weeks = 78 }

let _textbook name plain =
  {
    plain with
    name;
    base_weeks = 40;
    base_volatility_factor = 0.5;
    start_log_jump = 0.10;
    start_volume_factor = 2.5;
  }

let default =
  {
    enabled = false;
    first_date = Date.create_exn ~y:2013 ~m:Month.Jan ~d:1;
    last_date = Date.create_exn ~y:2022 ~m:Month.Dec ~d:31;
    kinds =
      [
        _textbook "textbook-3x" _plain_3x;
        _textbook "textbook-8x" _plain_8x;
        _plain_3x;
        _plain_8x;
      ];
  }

(* --- Dates and drift of one advance --------------------------------------- *)

let _week = 7
let _weekdays = 5

(* The weekday [n] weekdays after [monday]. *)
let _nth_weekday monday n =
  Date.add_days monday ((_week * (n / _weekdays)) + (n % _weekdays))

let _advance_days kind = _weekdays * kind.advance_weeks
let _end_of kind start = _nth_weekday start (_advance_days kind - 1)

let _even_drift kind =
  (Float.log kind.multiple -. kind.start_log_jump)
  /. Float.of_int (_advance_days kind)

let _extra_drift kind = kind.start_log_jump /. Float.of_int _weekdays

(* Planted log drift over the first [days] days of the advance. *)
let _applied kind days =
  (_even_drift kind *. Float.of_int days)
  +. (_extra_drift kind *. Float.of_int (Int.min days _weekdays))

(* Far below one day's drift: an even drift reaches exactly half half-way. *)
let _rounding_slack = 1e-9

let _half_of kind start =
  let half = (Float.log kind.multiple /. 2.0) -. _rounding_slack in
  let reached day = Float.(_applied kind (Int.( + ) day 1) >= half) in
  let day = List.find_exn (List.range 0 (_advance_days kind)) ~f:reached in
  _nth_weekday start day

let _start_dates config kind =
  Date.dates_between ~min:config.first_date ~max:config.last_date
  |> List.filter ~f:(fun date ->
      Day_of_week.equal (Date.day_of_week date) Mon
      && Date.( <= ) (_end_of kind date) config.last_date)

(* --- Validation ----------------------------------------------------------- *)

let _placebo_name = "placebo"

let _is_good_name name =
  (not (String.is_empty name))
  && (not (String.mem name ','))
  && not (String.equal name _placebo_name)

let _require condition message =
  if condition then Ok () else Status.error_invalid_argument message

let _positive x = Float.(is_finite x && x > 0.0)

let _validate_kind config ~calendar_start kind =
  let require condition message =
    _require condition (sprintf "winner kind %s: %s" kind.name message)
  in
  let base_days = _week * Int.max 1 kind.base_weeks in
  [
    require (_is_good_name kind.name) "bad name";
    require (kind.count >= 1) "count must be >= 1";
    require
      Float.(is_finite kind.multiple && kind.multiple > 1.0)
      "multiple must be > 1";
    require (kind.base_weeks >= 0) "base_weeks must be >= 0";
    require
      (_positive kind.base_volatility_factor)
      "base_volatility_factor must be > 0";
    require
      Float.(
        kind.start_log_jump >= 0.0 && kind.start_log_jump <= log kind.multiple)
      "start_log_jump must be in [0, log multiple]";
    require
      (_positive kind.start_volume_factor)
      "start_volume_factor must be > 0";
    require
      (kind.advance_weeks >= 1 && not (List.is_empty (_start_dates config kind)))
      "advance_weeks must be >= 1 and fit between the dates";
    require
      (Date.( >= )
         (Date.add_days config.first_date (-base_days))
         calendar_start)
      "no room for the base before first_date";
  ]

let validate config ~calendar_start ~calendar_end ~stock_count =
  let names = List.map config.kinds ~f:(fun kind -> kind.name) in
  let winners =
    List.sum (module Int) config.kinds ~f:(fun kind -> kind.count)
  in
  if not config.enabled then Ok ()
  else
    [
      _require (not (List.is_empty names)) "winners need at least one kind";
      _require
        (not (List.contains_dup names ~compare:String.compare))
        "winner kinds must have different names";
      _require (winners <= stock_count) "more winners than stocks";
      _require
        (Date.( <= ) config.last_date calendar_end)
        "winners' last_date is after the calendar";
    ]
    @ List.concat_map config.kinds ~f:(_validate_kind config ~calendar_start)
    |> Status.combine_status_list

(* --- Drawing -------------------------------------------------------------- *)

type window = {
  kind : kind;
  is_placebo : bool;
  start_date : Date.t;
  half_date : Date.t;
  end_date : Date.t;
}
[@@deriving eq, show]

let _draw_window ~rng (kind, starts, is_placebo) =
  let start = starts.(Stdlib.Random.State.int rng (Array.length starts)) in
  {
    kind;
    is_placebo;
    start_date = start;
    half_date = _half_of kind start;
    end_date = _end_of kind start;
  }

(* The numbers 0 to [count - 1] in random order. *)
let _shuffled ~rng count =
  let keyed =
    Array.init count ~f:(fun n -> (Stdlib.Random.State.float rng 1.0, n))
  in
  Array.sort keyed ~compare:(fun (a, _) (b, _) -> Float.compare a b);
  Array.map keyed ~f:snd

let draw config ~rng ~stock_count =
  let kinds =
    Array.of_list_map config.kinds ~f:(fun kind ->
        (kind, Array.of_list (_start_dates config kind)))
  in
  let planted =
    Array.concat_map kinds ~f:(fun (kind, starts) ->
        Array.create ~len:kind.count (kind, starts, false))
  in
  let placebo n =
    let kind, starts = kinds.(n % Array.length kinds) in
    (kind, starts, true)
  in
  let placebos = Array.init (stock_count - Array.length planted) ~f:placebo in
  let stocks = _shuffled ~rng stock_count in
  let windows =
    Array.map (Array.append planted placebos) ~f:(_draw_window ~rng)
  in
  let in_stock_order = Array.zip_exn stocks windows in
  Array.sort in_stock_order ~compare:(fun (a, _) (b, _) -> Int.compare a b);
  Array.map in_stock_order ~f:snd

(* --- Effect on a day ------------------------------------------------------ *)

type day_change = { drift : float; own_volatility : float; volume : float }

let _no_change = { drift = 0.0; own_volatility = 1.0; volume = 1.0 }

let _change_in_advance { kind; start_date; _ } date =
  let drift = _even_drift kind in
  if Date.( < ) date (Date.add_days start_date _week) then
    {
      _no_change with
      drift = drift +. _extra_drift kind;
      volume = kind.start_volume_factor;
    }
  else { _no_change with drift }

let _change_of_winner window date =
  let { kind; start_date; end_date; _ } = window in
  let base_start = Date.add_days start_date (-_week * kind.base_weeks) in
  if Date.( < ) date base_start || Date.( > ) date end_date then _no_change
  else if Date.( < ) date start_date then
    { _no_change with own_volatility = kind.base_volatility_factor }
  else _change_in_advance window date

let change window date =
  match window with
  | None | Some { is_placebo = true; _ } -> _no_change
  | Some window -> _change_of_winner window date

(* --- Truth file ----------------------------------------------------------- *)

let truth_header =
  "symbol,kind,placebo_of,start_date,half_date,end_date,eve_close,half_close,end_close"

(* Last close on or before [date]. *)
let _close_at bars date =
  List.take_while bars ~f:(fun (bar : Types.Daily_price.t) ->
      Date.( <= ) bar.date date)
  |> List.last_exn
  |> fun bar -> sprintf "%.4f" bar.close_price

let truth_row ~symbol window ~bars =
  let { kind; is_placebo; start_date; half_date; end_date } = window in
  let label, copied =
    if is_placebo then (_placebo_name, kind.name) else (kind.name, "")
  in
  let eve = Date.add_days start_date (-1) in
  [ symbol; label; copied ]
  @ List.map [ start_date; half_date; end_date ] ~f:Date.to_string
  @ List.map [ eve; half_date; end_date ] ~f:(_close_at bars)
  |> String.concat ~sep:","
