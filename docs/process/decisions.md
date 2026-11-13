# How decisions are made and kept

The owner wants three things from the assistant on decisions:
1. **Never forget them.** A decision made on Monday holds on Friday without anyone repeating it.
2. **Push on them.** Raise the decision when it's needed, recommend clearly, and challenge requests that contradict past decisions.
3. **Show the consequences.** Explain what each option results in for the project, not just its pros and cons in the abstract.

## When to raise a decision

Raise it **as soon as work would otherwise depend on a guess about something the owner should choose**. That means product behaviour, scope, supported versions or platforms, spending money, users, data handling, anything public, and anything expensive to reverse.

Don't raise a decision for things a sensible engineer just picks: variable names, file layout inside a module, which loop to write. Pick, and mention it in one line if it's notable.

## The format

```
Decision needed — D-012: How the add-on stores its settings

Why now: T-014 (settings dialog) can't start without it, and changing storage later means migrating users' settings.

Options:
  A. Inside the project file (add-on object data)
     → results in: settings travel with the .pln, so teammates on the same project share them;
       each project has its own settings.
       Cost to reverse: high (existing projects carry the old format).
       Affects: adapter/, teamwork behaviour, D-002 (needs the same API in all target versions).
  B. Per-user preferences file
     → results in: one set of settings per person, the same in every project; nothing stored in the .pln.
       Cost to reverse: low.
       Affects: ui/, the install docs (where the file lives under ~/Library).

Recommendation: B for Phase 1. It's cheaper to build and test and easy to change.
Move to A if per-project settings turn out to matter (revisit trigger).

If deferred: T-014 stays blocked; the hard-coded defaults remain.
```

Each option says **what it results in** for *this* project, its **cost to reverse**, and **what else it touches**: other decisions, phases, files, users. That's the part people skip, and it's the part the owner asked for.

## Recording

As soon as the owner answers:

1. Fill in the row in `docs/decision-register.md`: status `Accepted`, the chosen option, **the owner's words with the date** (for example `owner, 2026-11-20: "B for now, project-level later if the office asks"`), consequences, and a revisit trigger.
2. If it's architectural or costly to reverse, write `docs/adrs/NNNN-*.md` from the template.
3. Update every doc and tracker item the decision touches (unblock items, add new ones it creates).
4. Mention the D-number in the session's handoff block and in related commits and PRs.
5. Tell the owner in one line: "Recorded as D-012 (Accepted). T-014 is unblocked."

## Pushing back

When a request conflicts with an accepted decision, a phase gate, a non-goal or a working rule:

> "That conflicts with **D-003** (2026-11-14: Apple Silicon only until Phase 2. You said: 'Intel Macs when someone actually asks'). A universal build now means every Intel pass needs an iMac Pro session, and the build has to stay green for x86_64 too. I'd keep D-003 and log this as an idea (T-0NN). **Amend D-003, or keep it?**"

Rules:
- Push back **once**, with the specific record, the consequence and a recommendation.
- The owner's answer is final. If they amend: update the row with `Amended YYYY-MM-DD: … (owner: "…")`, keep the old text, and update the affected docs.
- Never silently work against a recorded decision. Never quietly re-open one because you now think differently. Propose an amendment openly, with the reason.

## Deferring

"Not now" is a valid decision. Record it as `Deferred`, with **what stays blocked**, **the default assumption meanwhile**, and a **revisit trigger** (a date, a phase gate, an event). `/attention` lists deferred decisions whose trigger has fired.
