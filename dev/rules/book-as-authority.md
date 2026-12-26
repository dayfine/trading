# The book is a first-class resource — consult the source, then cache the answer

**Whenever a specific faithfulness question is in doubt, read Stan Weinstein's
book.** It is available in local dev sessions. The distilled reference is a
summary of it, not a replacement for it.

User instruction, 2026-08-20: *"Book faithfulness is [a] problem hard to
enforce — but the book is available locally and should be a first class resource
whenever we are in doubt with specific faithfulness question."*

**⚠ "Available locally" means local dev sessions only — not GHA / remote
agents.** See "Environment-aware protocol" below before assuming the source is
reachable (issue #2457).

## Why this rule exists

Book faithfulness is the one validation axis with **no tooling at all**. There
is no check in `trading/devtools/` or `.github/`; "faithful" appears only in
`.mli` prose. Enforcement is qc-behavioral's manual S1–S6 / L1–L4 / C1–C3
checklist, read per-PR by an agent.

That is not fixable by automation — faithfulness is a question about intent and
interpretation, not a predicate over source. What *is* fixable is the cost of
looking up the answer, and whether the answer survives the session that found it.

## Where it is

```
/Users/difan/Downloads/Books/weinstein/        # the working copy: read this
  README.md    # how far to trust it, above all the price fractions
  book.md      # full text, read from the page images and corrected (~478 KB)
  charts.md    # one row per figure (305): page, image, label source, "shows"
  figures/     # one cropped PNG per figure, caption included: c03-02.png = Chart 3-2
/Users/difan/Downloads/Books/486827303-Stan-Weinstein-s-Secrets-For-Profiting-in-Bull-and-Bear-Mark-pdf.pdf
```

The source is a 358-page scan with an OCR text layer (ABBYY FineReader 9). The
working copy was built from it on 2026-12-25 with `~/Projects/bookparse`
(dayfine/bookparse, private, macOS only, called scanfigs until that day; `README.md`
in the folder has the command). It replaced the parse of 2026-12-24, which is kept
beside it as `weinstein-v1/`. All 250 captioned charts are there under their printed
numbers; pictures without a caption, mostly quiz charts, are `pNNN-k.png` by PDF page.

**Price fractions were reconstructed.** The PDF shows most of them as debris (`37³/s`
for 37⅜). Its glyphs settle 266 of the 385 and 116 were inferred; `corrections.tsv` in
the folder says from what. Look there before a rule rests on a single price.

**Do not commit any of it — it is purchased copyrighted
material, and this stays true regardless of environment.** Do not extract,
upload, or route it through any secret/artifact store for CI either — the
constraint is "never leaves the local machine," not "never leaves git."

**Text first, charts when the question is visual.**
- Search `book.md`. `<!-- page N -->` marks each PDF page, and every chart sits
  inline as `[CHART 3-2 -> figures/c03-02.png]` where its caption was.
- Weinstein teaches the judgement calls by example: how flat a "flattening" MA is,
  base width, the size of a breakout's volume surge, where resistance and the stop
  sit, what a failed breakout or a Stage 3 top looks like. For those, open the chart
  image with the Read tool (well under a page: about 0.4 of one).
- Every figure has a line in the `shows` column of `charts.md` on what it adds beyond
  the prose: read that before the image, and improve it when the image shows more.

These are **macOS local paths** (`/Users/...`). They exist only on the machine
where the book was purchased — never on a GHA runner or any other
remote/ephemeral environment. Detect which situation you're in before relying
on it:

```bash
[ -f /Users/difan/Downloads/Books/weinstein/book.md ] \
  && echo "local: book reachable" || echo "remote: book absent — use the environment-aware protocol below"
```

### Searching

The old `-pdf.txt` extraction beside the PDF has OCR letter-spacing runs
(`the y e a r s`, about 2,000 of them) that defeat phrase greps; do not use it.
`book.md` has none. Line breaks and hyphenation (`in- stead`) still split
phrases, so **search short distinctive terms** (`30-week`, `Stage 2`,
`breakout`, `protective stop`, `relative strength`) and read the context. Never
conclude "the book doesn't say X" from one failed multi-word grep — that is a
negative existence claim on an unreliable search surface (see
`feedback_check_memory_before_claiming_about_code`).

## The three-tier protocol

1. **`docs/design/weinstein-book-reference.md`** (423 lines) — the distilled
   decision rules. If it answers the question, you are done.
2. **The book** — whenever the reference is **silent**, **ambiguous**, or a
   faithfulness claim is **contested**. This is the authority; tier 1 is a
   summary of it, and a summary cannot settle a dispute about its own scope.
3. **Write the answer back to tier 1.** Append the resolved question, the
   answer, and a citation: **chapter plus a short distinctive quote — not a page
   number**, because book and PDF page numbers differ (cite `charts.md` ids for charts).

Step 3 is the load-bearing step. It turns the reference into a **cache of
resolved faithfulness questions that grows toward the questions actually
asked**, with the book as the backing store. The judgment still happens per
question; it just happens *once*.

## Environment-aware protocol

The three-tier protocol above assumes tier 2 (the book) is reachable. That is
true in local dev sessions and false everywhere else — GHA runners have no
`/Users` filesystem at all (issue #2457). The protocol branches on that fact
rather than silently degrading:

1. **Local sessions (path exists).** Unchanged — run the three-tier protocol
   as written above. Tier 2 and tier 3 (write-back) both apply.

2. **GHA / remote agents (path absent).** The book is not reachable. Do not
   fall back to it silently and return a normal-looking verdict — that is the
   failure mode this section exists to close (an agent that can't find the
   book but says nothing looks identical to one that checked and found no
   issue).
   - (a) Rely on tier 1, `docs/design/weinstein-book-reference.md`, as the
     operative authority for the review.
   - (b) When tier 1 is **silent or ambiguous** on the specific question —
     precisely the case that would normally send you to tier 2 — do **not**
     guess, and do **not** treat the reference's silence as "the book doesn't
     say X." A negative-existence claim needs the real search surface (the
     book itself, per "Searching" above); the reference being quiet is not
     that surface. Instead, record the unresolved question explicitly in the
     review output as:
     ```
     BOOK-CHECK-NEEDED: <the specific faithfulness question, phrased so a
     later session can look it up directly>
     ```
     and mark the affected checklist row `PLAUSIBLE-pending-book` rather than
     `PASS` or `FAIL`. This is a distinct status from both — it means "no
     contradiction found against tier 1, but tier 1 does not settle it, and
     the authoritative check has not run."
   - (c) The next **local** session resolves queued `BOOK-CHECK-NEEDED` items:
     read the book (tier 2), settle the question, and write the answer back
     into tier 1 (tier 3) with its chapter + quote citation. That write-back
     is what shrinks the gap over time — every resolved item becomes
     something a future GHA reviewer can answer from tier 1 alone.

**Detection hint:** `[ -f "<path>" ]` (see "Where it is" above) tells you
which of the two branches applies. Check it once at the start of a
book-faithfulness review rather than assuming based on where the session
happens to be running.

## When this fires

- A PR adapts a dial and must cite Weinstein authority
  (`.claude/rules/weinstein-faithful-core.md` W2).
- qc-behavioral fills an S / L / C row and the reference does not clearly cover
  the case.
- Someone claims a mechanism is or is not faithful and the record disagrees, or
  is silent.
- A default or convention is found to diverge from the book — e.g. the record
  convention's non-book market + deep-floor fill rule
  (`project_fill_model_inversion`), which remains an open decision.

## What this rule does not do

It does not make faithfulness checkable by a linter, and it does not license
citing the book to justify a mechanism the book does not discuss. The spine in
`.claude/rules/weinstein-faithful-core.md` still governs what may be adapted at all; this rule
only governs **how to find out what the book actually says**.

Related: `.claude/rules/weinstein-faithful-core.md`,
`dev/rules/qc-behavioral-authority.md`,
`docs/design/weinstein-book-reference.md`, issue #2457 (GHA-unreachable path).
