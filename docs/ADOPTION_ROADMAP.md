# Building genuine adoption

The baseline is in [BASELINE_AUDIT.md](BASELINE_AUDIT.md). This is a sequence of useful work, not a promise of dates, contributors, downloads or vendor eligibility.

## First: a trustworthy evaluation path

Resolve the storage/authentication blockers in [PRIVACY.md](PRIVACY.md), keep the setup reproducible, and maintain passing CI. Use synthetic examples and document what is and is not tested. Do not invite researchers to put identifiable data into the current prototype.

## Candidate contribution tasks

These are proposed tasks grounded in current source. They have not been opened as GitHub issues or assigned labels.

| Task | Why it matters | Acceptance evidence |
| --- | --- | --- |
| Native PIN upgrade validation | OS-backed migration now has fault tests; hardware behavior still needs proof | Same-app upgrade, reboot, locked-keystore and recovery results on Android/iOS |
| Draft retention and deletion | Draft contents now migrate into encrypted Isar snapshots; device/backup lifecycle still needs review | Native lifecycle tests and a documented retention/deletion policy |
| Export row builder | Two screens duplicate assembly | Same synthetic output, missing-field coverage, no plugin dependency |
| Image lifecycle | Paths and orphan files are not fully managed | Capture/import/delete tests with synthetic images, including failures |
| Offline fonts | Runtime font retrieval weakens offline promises | Licensed bundled assets or fallback; network-disabled device test |
| Arabic UI and accessibility | Arabic docs do not provide an Arabic UI | RTL and screen-reader checks with synthetic screenshots |
| Native build verification | Platform scaffolding is not a tested release | Reproducible Android/iOS builds, permissions review, production signing design |

Security and migration work needs experienced review. Start newcomers on focused documentation, export test cases or accessibility reproductions; do not label high-risk changes as easy.

## Find real users

After evaluation is safe, ask a small number of Flutter developers and research-tool maintainers to try a synthetic workflow and report one concrete problem. Publish a reproducible demo and the measured limitations. Outreach messages and public issues should be reviewed for patient data before posting. No messages or invitations were sent as part of this work.

Review contributions for usefulness and maintainability, explain rejection decisions, and credit authors through normal Git history. Avoid artificial PR splitting, reciprocal stars, purchased activity or counting maintainer/bot edits as external community participation.

## Track evidence honestly

Maintain dated snapshots of stars, forks, GitHub contributors, merged external PRs and unique external human PR authors. Count PRs and people separately. Exclude the owner and known bots; association labels and account identity do not prove organisational independence.

For a package, record verified integrations and release feedback with links. Do not claim dependent repositories or download numbers without a dated source and a defined method.

Current vendor-programme rules and eligibility have not been evaluated in this audit. The older conversation is not evidence of qualification.
