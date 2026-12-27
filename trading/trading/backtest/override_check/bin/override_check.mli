(** Checks strategy-config overrides before a run is queued:
    [override_check.exe '((screening_config ((max_buy_candidates 60))))' ...].

    Each argument is applied on its own to the default config with
    {!Backtest.Overlay_validator.apply_overrides}, the merge the backtest runner
    uses, so a field that does not exist, a field under the wrong parent and a
    value of the wrong type are all refused here with the runner's own message.
    Prints that message for each refused override. Exit 0 = all accepted, 1 = at
    least one refused, 2 = no argument. Called by
    [dev/scripts/experiment_proposal_check.sh]. *)
