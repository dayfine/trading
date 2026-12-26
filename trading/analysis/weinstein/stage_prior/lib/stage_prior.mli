(** The previous week's stage, derived from the bars alone (issue #3883).

    {!Stage.classify} needs last week's stage to read a flat or mixed week. A
    caller that runs every week can store it; a caller that starts from nothing
    each week (the weekly picks) cannot, and a stored value depends on when the
    storing run began. {!of_callbacks} recovers it from the series instead.

    Most weeks do not need the previous stage at all: a rising average with
    price mostly above it is Stage 2, and a falling one with price mostly below
    it is Stage 4, whatever came before. Such a week is an {b anchor}. The
    function finds the newest anchor before the current week, then runs the
    existing classifier forward from it to the previous week.

    So the answer depends only on the bars from the anchor's own averaging
    window onwards. Two callers holding different amounts of older history get
    the same answer, weeks-in-stage counters included, as long as both hold that
    span. *)

val of_callbacks :
  config:Stage.config ->
  callbacks:Stage.callbacks ->
  max_weeks:int ->
  Weinstein_types.stage option
(** [of_callbacks ~config ~callbacks ~max_weeks] is the stage of [week_offset:1]
    in [callbacks], where [week_offset:0] is the current week. Offset 0 is never
    read.

    An anchor is a week on which every possible previous stage, and none, gives
    the same stage and the same late-Stage-2 flag, and on which the average is
    defined at every offset the slope method reads (so a short series cannot
    pose as one). The search covers offsets [1..max_weeks].

    [None] when there is no anchor in range or the series runs out first: the
    previous stage is then not determined by the bars at hand, and the caller
    classifies without one.

    The weeks counter counts from the anchor, not from the start of the stage.
    In a steady advance the previous week is itself an anchor, so it reads
    [Stage2 { weeks_advancing = 1; _ }]. That is what makes the value the same
    for every caller.

    The guarantee holds for [Sma] and [Wma] with [MaSlope] (the defaults). [Ema]
    and [Segmentation] read the whole series, so there two callers agree only
    when they pass the same series. *)
