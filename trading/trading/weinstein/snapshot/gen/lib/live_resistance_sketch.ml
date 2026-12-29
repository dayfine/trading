open Core
module Resistance_sketch = Snapshot_pipeline.Resistance_sketch
module Adjusted_basis = Snapshot_pipeline.Adjusted_basis

(* Transpose the one-day band-major histogram columns [arrays.hist.(cell).(0)]
   (cell [band * n_buckets + bucket]) into the [Resistance_supply.sketch]
   age-band matrix [hist_bands.(band).(bucket)]. Extracted from [_sketch_of] to
   keep that record literal within the nesting limit. *)
let _hist_bands_of ~(arrays : Resistance_sketch.t) =
  let n_bands = Resistance_supply.n_age_bands in
  let n_buckets = Array.length arrays.hist / n_bands in
  let cell ~band ~bucket = arrays.hist.((band * n_buckets) + bucket).(0) in
  Array.init n_bands ~f:(fun band ->
      Array.init n_buckets ~f:(fun bucket -> cell ~band ~bucket))

(* The scalar sketch of a one-day [arrays]. [last_bar] is already on the
   split/dividend-adjusted basis (#2133 — see [of_daily_bars]), so the anchor is
   the bar's ADJUSTED close: the same value an adjusted-basis warehouse's
   [Adjusted_close] column stores, which the adjusted-basis side-table reader
   anchors on. *)
let _sketch_of ~(arrays : Resistance_sketch.t) ~(last_bar : Types.Daily_price.t)
    : Resistance_supply.sketch =
  {
    Resistance_supply.max_high_130w = arrays.max_high_130w.(0);
    max_high_260w = arrays.max_high_260w.(0);
    max_high_520w = arrays.max_high_520w.(0);
    bars_seen = arrays.bars_seen.(0);
    hist_bands = _hist_bands_of ~arrays;
    anchor_close = last_bar.close_price;
  }

let of_daily_bars (daily_bars : Types.Daily_price.t list) :
    Resistance_supply.sketch option =
  (* Rescale to the adjusted basis (#2133) up front so BOTH the sketch columns
     (via [compute_last_day], which rescales too — idempotent) AND the anchor
     [_sketch_of] reads from the last bar's close are on the adjusted scale. *)
  let bars =
    Array.of_list (List.map daily_bars ~f:Adjusted_basis.to_adjusted_basis)
  in
  let n = Array.length bars in
  if n = 0 then None
  else
    let arrays = Resistance_sketch.compute_last_day ~bars_arr:bars in
    Some (_sketch_of ~arrays ~last_bar:bars.(n - 1))
