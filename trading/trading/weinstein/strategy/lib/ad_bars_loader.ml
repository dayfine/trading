(* The one A-D loader both callers share, so [ad_splice_rescale] reaches it. *)
let load ~(config : Weinstein_strategy_config.config) ~data_dir =
  Ad_bars.load_with ~rescale:config.ad_splice_rescale
    ~max_interior_gap_days:Ad_bars.default_max_interior_gap_days ~data_dir
