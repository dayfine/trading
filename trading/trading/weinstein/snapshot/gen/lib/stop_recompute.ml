open Core

let for_held_long ~stops_config ~initial_stop_buffer ~entry_price ~bars ~as_of =
  if List.is_empty bars then None
  else
    let state =
      Weinstein_stops.compute_initial_stop_with_floor ~config:stops_config
        ~side:Trading_base.Types.Long ~entry_price ~bars ~as_of
        ~fallback_buffer:initial_stop_buffer
    in
    Some (Weinstein_stops.get_stop_level state)
