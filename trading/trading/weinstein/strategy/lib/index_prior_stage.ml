let search_weeks = 260

let from_bars ~bar_reader ~stage_config ~index_symbol ~current_date =
  let weekly =
    Bar_reader.weekly_view_for bar_reader ~symbol:index_symbol ~n:search_weeks
      ~as_of:current_date
  in
  let callbacks =
    Panel_callbacks.stage_callbacks_of_weekly_view ~config:stage_config ~weekly
      ()
  in
  Stage_prior.of_callbacks ~config:stage_config ~callbacks
    ~max_weeks:search_weeks
