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

### R-001: Nothing merges without the owner's explicit go
- **Set:** kit default (confirm at bootstrap)
- **Why:** the owner reviews and tests in Archicad before code lands on `main`.
- **How to apply:** prepare the PR fully. Merge only after the owner says "merge" for *that* PR. Approval for one PR doesn't carry over to the next.

### R-002: Real Archicad projects are read-only for the assistant
- **Set:** kit default (confirm at bootstrap)
- **Why:** losing a client or work project file is far worse than any bug.
- **How to apply:** automated tests and scripts only open copies in `tests/fixtures/`. Never point a script at a path outside the repo without asking.

### R-003: Free tiers unless the owner approves spending
- **Set:** kit default (confirm at bootstrap)
- **Why:** paid plans, CI minutes and signing certificates cost money.
- **How to apply:** before suggesting anything that costs money (GitHub plan, paid CI minutes, code-signing certificate, a paid service), say what it costs and what the free alternative gives up.
