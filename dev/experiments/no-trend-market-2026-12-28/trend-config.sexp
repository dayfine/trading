((calendar
  ((start_date 2010-01-01) (years 13) (days_per_year 261) (intraday_steps 78)
   (overnight_variance_share 0.25) (continuous_extremes false)))
 (volatility
  ((market_annual 0.16) (sector_annual 0.1) (own_annual_min 0.2)
   (own_annual_max 0.7) (garch_alpha 0.06) (garch_beta 0.92)))
 (stocks
  ((count 500) (symbol_prefix NT) (beta_min 0.6) (beta_max 1.6)
   (start_price_min 8) (start_price_max 150)))
 (volume
  ((start_dollars_min 2000000) (start_dollars_max 100000000)
   (move_sensitivity 0.35) (noise_sd 0.3)))
 (trend ((enabled true) (annual_drift 0.8) (mean_duration_days 500)))
 (context
  ((index_symbol GSPC.INDX) (index_start_price 1000)
   (sector_etfs
    ((XLK "Information Technology") (XLF Financials) (XLE Energy)
     (XLV "Health Care") (XLI Industrials) (XLP "Consumer Staples")
     (XLY "Consumer Discretionary") (XLU Utilities) (XLB Materials)
     (XLRE "Real Estate") (XLC "Communication Services")))
   (global_indices (GDAXI.INDX N225.INDX ISF.LSE)) (global_beta 0.7)
   (global_own_annual 0.12) (write_context_series true))))
