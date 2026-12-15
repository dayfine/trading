open Core

let survives_sector_filter ~sector_map ~symbol (stage_result : Stage.result) =
  match Hashtbl.find sector_map symbol with
  | None -> true
  | Some (sector_ctx : Screener.sector_context) -> (
      match (stage_result.stage, sector_ctx.rating) with
      | Weinstein_types.Stage2 _, Screener.Weak -> false
      | Weinstein_types.Stage4 _, Screener.Strong -> false
      | _ -> true)

let _stage_admits_side ~(side : Trading_base.Types.position_side)
    (stage_result : Stage.result) =
  match (side, stage_result.stage) with
  | Trading_base.Types.Long, Weinstein_types.Stage2 _ -> true
  | Trading_base.Types.Short, Weinstein_types.Stage4 _ -> true
  | _ -> false

let _macro_admits_side ~(config : Weinstein_strategy_config.config)
    ~(macro_result : Macro.result) ~(side : Trading_base.Types.position_side) =
  match side with
  (* {!Long_entry_macro_gate} is the same gate the cascade applies to a fresh
     candidate, so an armed [deteriorating_blocks_longs] or
     [index_stage_veto_blocks_longs] cancels the resting ticket too. *)
  | Trading_base.Types.Long ->
      Long_entry_macro_gate.admits ~config ~macro_result
  | Trading_base.Types.Short ->
      Screener.shorts_admitted_by_macro
        ~neutral_blocks_shorts:config.neutral_blocks_shorts macro_result.trend

let still_qualifies ~config ~macro_result ~sector_map ~stage ~side ~symbol =
  match stage with
  | None -> false
  | Some (stage_result : Stage.result) ->
      _stage_admits_side ~side stage_result
      && _macro_admits_side ~config ~macro_result ~side
      && survives_sector_filter ~sector_map ~symbol stage_result
