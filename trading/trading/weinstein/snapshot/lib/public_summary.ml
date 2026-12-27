open Core

let default_config_path = "dev/weekly-picks/record-config-overrides.sexp"

(* Scores print as the sexp prints them ([100], [87.5]), which is how the
   record's [.sexp] carries them and how the committed summaries read. *)
let _num x = Sexp.to_string (Float.sexp_of_t x)

let _header ~config_path (snap : Weekly_snapshot.t) =
  sprintf
    "# Weekly picks — %s (public summary)\n\n\
     System version: `%s`. Generated with `%s` (README, \"Weekly cadence\"). \
     Price-free summary: the full record (entries, stops, tickets, charts, \
     validation) is in the private `dayfine/trading-results` repo under the \
     same path.\n\n"
    (Date.to_string snap.date) snap.system_version config_path

let _macro (snap : Weekly_snapshot.t) =
  sprintf "## Macro\n\n**%s** (score %s)\n\n" snap.macro.regime
    (_num snap.macro.score)

let _sectors ~title names =
  let body =
    match names with
    | [] -> "(none)\n"
    | _ -> String.concat (List.map names ~f:(sprintf "- %s\n"))
  in
  sprintf "## %s\n\n%s\n" title body

let _row i (c : Weekly_snapshot.candidate) =
  sprintf "| %d | %s | %s | %s | %s |\n" (i + 1) c.symbol c.grade (_num c.score)
    c.sector

let _candidates ~title cands =
  match cands with
  | [] -> sprintf "## %s\n\n(none)\n\n" title
  | _ ->
      sprintf
        "## %s\n\n\
         | Rank | Symbol | Grade | Score | Sector |\n\
         |---|---|---|---|---|\n\
         %s\n"
        title
        (String.concat (List.mapi cands ~f:_row))

let _beyond_title ~label ~shown ~beyond ~note =
  sprintf "%s candidates (%d, %d more eligible beyond the cap%s)" label shown
    beyond note

(* The shorts-on run renders its report with every short (weekly.sh). *)
let _short_note ~shorts_enabled shown =
  if (not shorts_enabled) && shown > Report_renderer.default_short_display_limit
  then
    sprintf "; the rendered report shows the top %d"
      Report_renderer.default_short_display_limit
  else ""

let _longs (snap : Weekly_snapshot.t) =
  _candidates snap.long_candidates
    ~title:
      (_beyond_title ~label:"Long"
         ~shown:(List.length snap.long_candidates)
         ~beyond:snap.long_eligible_beyond_cap ~note:"")

let _shorts_note ~shorts_enabled =
  if shorts_enabled then
    "_Shorts are on: the config sets enable_short_side true, so short tickets \
     are placed and carried in the standing-ticket table._\n"
  else
    "_Shorts are report-only: the record config sets enable_short_side false._\n"

let _shorts ~shorts_enabled (snap : Weekly_snapshot.t) =
  let shown = List.length snap.short_candidates in
  let table =
    _candidates snap.short_candidates
      ~title:
        (_beyond_title ~label:"Short" ~shown
           ~beyond:snap.short_eligible_beyond_cap
           ~note:(_short_note ~shorts_enabled shown))
  in
  if shown = 0 then table else table ^ _shorts_note ~shorts_enabled

(* Issue #3825: resting orders from earlier lists, price-free (symbol, placement
   date, weeks standing). Omitted when there is none, so a week without them
   renders byte-identically to before. *)
let _standing_row (s : Weekly_snapshot.standing_ticket) =
  sprintf "| %s | %s | %d |\n"
    (Standing_ticket_table.symbol_label s)
    (Date.to_string s.placed) s.weeks_standing

let _standing (snap : Weekly_snapshot.t) =
  match snap.standing_tickets with
  | [] -> ""
  | tickets ->
      sprintf
        "## Standing tickets from earlier weeks\n\n\
         | Symbol | Placed | Weeks standing |\n\
         |---|---|---|\n\
         %s\n"
        (String.concat (List.map tickets ~f:_standing_row))

let render ?(config_path = default_config_path) ?(shorts_enabled = false)
    (snap : Weekly_snapshot.t) =
  String.concat
    [
      _header ~config_path snap;
      _macro snap;
      _sectors ~title:"Strong sectors" snap.sectors_strong;
      _sectors ~title:"Weak sectors" snap.sectors_weak;
      _longs snap;
      _shorts ~shorts_enabled snap;
      _standing snap;
    ]
