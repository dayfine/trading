# Old record against new baseline (2026-12-29)

A descriptive comparison of runs that already exist; no backtest was run for it. `READ.md` is the reading, `scripts/` holds
the scripts and their outputs. The scripts read trade tables in the private results repo and price files on the main
checkout (`TRADING_RESULTS`, `MAIN_CHECKOUT`, see `scripts/bon-env.sh`), and write priced marks to `~/.cache/baseline-old-vs-new` (`BON_WORK`), which
must never be committed. Superseded: `08-why`,
`23-cause` and `30-cause2` (quote `31-cause3`), but later scripts still read the files the first two write.
