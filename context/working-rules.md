# Working rules (from the owner)

Standing rules the owner has set. They override the defaults in `AGENTS.md` §5. The assistant adds a rule **only when the owner states or confirms it**, and asks before changing or removing one.

Format for each rule:

```
### R-NNN: <short rule>
- **Set:** YYYY-MM-DD, owner: "<their words>"
- **Why:** <the reason, if given (incident, preference, constraint)>
- **How to apply:** <when it applies and what to do>
```

---

### R-001: An agreed plan runs without approvals; releases wait for the wrap-up
- **Set:** 2026-12-28, owner: "after a plan has been completely spoken through and agreed on", "I can then leave you to implement without my need to approve everything"; "For production lets let it wait for the wrap-up" (D-014). Replaces "Nothing merges without the owner's explicit go"
- **Why:** the owner nearly always said yes, so asking per PR mostly held up the work.
- **Here:** merging to `main` publishes the plugin, so a new version waits for the wrap-up.
- **How to apply:** AGENTS.md §5, "An agreed plan runs without approvals". Work outside an agreed plan: prepare the PR fully, wait for CI, give the owner the exact merge command, and merge only after they say "merge" for *that* PR.

### R-002: Real data and production are off-limits without asking
- **Set:** kit default (confirm at bootstrap)
- **Why:** losing real data, or breaking something people use, is far worse than any bug.
- **How to apply:** tests and scripts run against local or test data only. Ask before touching production, real user or client data, or anything outside the repo.

### R-003: Free tiers unless the owner approves spending
- **Set:** kit default (confirm at bootstrap)
- **Why:** paid plans, CI minutes and signing certificates cost money.
- **How to apply:** before suggesting anything that costs money (a paid plan, CI minutes beyond the free quota, hosting, a paid API), say what it costs and what the free alternative gives up.
