# Next-session priorities, 2026-12-25

Supersedes `next-session-priorities-2026-12-22.md` (its carried backlog still stands).

## Done since 12-22

- **#3834 A/B read** (#3879): `ad_splice_rescale` is GATE-INERT. It moves the Momentum Index after the 2020-02-10
  join on every seed but flips no macro vote on any of 1,335 Fridays; trades identical on 5/5 seeds. With the flag
  off the trades also match the #3831 MI40 arm byte for byte on a newer build.
- **USER 12-25: merge #3835 default-off** (a data-correctness call, not a performance one). `do-not-merge` lifted,
  both QC gates re-run at the post-merge tip, merged as 80cb50863. Flipping the default would be its own PR.
- **USER 12-25: deleted** `results/momentum-index-period-k0/k3-rerun-69f47e0cf` (duplicate-run leftovers).
- **Book packs** (local only, never commit): Weinstein, Natenberg and Taleb processed with `scanfigs`
  (dayfine/scanfigs, private, macOS only), cropped and labelled figures, `scanfigs verify` report per book.
  Rule pointer in `dev/rules/book-as-authority.md` (#3880, #3881).
- **Weinstein chart audit** (#3882, `dev/notes/weinstein-chart-audit-2026-12-24.md`): all 259 charts read against
  the code, 22 replay windows, Momentum Index replay. Main decisions largely match; the main divergence is the
  flat-MA band (D1: a −0.5 %/4 wk slope counts as declining, so the code calls Stage 4 where Weinstein sees a flat
  MA). Follow-up screens in umbrella issue #3883.

## Next

1. **Saturday 12-26 weekly picks:** first run with MI40 and the shorts profile. Check UNM and the 12-18 banks
   (JPM, ZION, USB, AMP) carry forward in the watchlist, the shorts summary says "Shorts are on", and the log is
   clean (`tail -3 ~/Library/Logs/trading-weekly-picks.log`).
2. **#3883 screens**, D1 flat-MA first: how many record-config trades sit on a near-flat Stage 4 / Stage 3 call
   and how they did. Read-only on existing 26y artifacts.
3. **Quiz-chart test set:** crop the ch. 2-3 quiz charts (book answers give stage labels) as a labelled set for the
   stage classifier; re-crop 3-32.
4. **Parallelism stage 0** (`dev/plans/domains-parallelism-2026-12-20.md`): domain pool + benchmark.
5. **OCaml 5.5** (#3847), not before 12-27. **#3868** short time-exit screen.
6. Housekeeping: issue triage (open count over the cap of 20), status-file reconcile, reorg 1.5+.

## Notes left by QC on #3835 (non-blocking)

- The round-to-nearest step in the rescale factor is untested.
- The kit PREREG says the rescale touches only bars after the join; the code also scales synthetic NYSE-hole fills
  before it (pinned by a test, no effect on committed data).

## Decisions waiting (deferred to 11:00 PT)

None.
