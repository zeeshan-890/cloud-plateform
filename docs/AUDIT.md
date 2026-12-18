# Repository audit (18 December 2026)

This is a review of the repository and its contributor, build, deployment, and security paths. It records changes prepared on the open source readiness branch. It does not certify a deployed installation; the deployment tests in `e2e` require a disposable Linux target.

## Findings and changes

| Area | Finding | Change |
|---|---|---|
| Open source basics | The repository had no license, contribution process, code of conduct, or private reporting route. | Added Apache-2.0, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`, issue forms, and a pull request template. Enabled GitHub private vulnerability reporting. |
| CI and releases | Image publication could run independently of failing checks. Several checks failed due to formatting, missing environment documentation, and test portability. | Made publication depend on CI, added the same gate to releases, corrected formatting and test fixtures, and expanded script and environment checks. |
| Dependencies | The dashboard had dependencies with known production advisories. Go binary scanning found reachable issues in Redis, `x/text`, `pgx`, and `golang-jwt`. | Updated each affected dependency across the workspace, refreshed lockfiles and checksums, and checked the production dashboard tree with `npm audit --omit=dev`. |
| Deployment correctness | A pending GitHub CI hold could match the wrong branch or commit; settings changes could leave an outdated hold. | Match both branch and commit and update hold behavior. Holds created before this change expire without deploying; push again or deploy manually. |
| Runtime jobs | The accepted job response could be copied while the worker wrote completion fields, and caller-owned command or environment data could be reused. | Create the identifier and container name before starting the worker, clone request data, and return an independent accepted-state snapshot. |
| API boundaries | JSON decoding could accept trailing data after a limited body; signed internal requests could follow redirects; access grants could contain inconsistent project data. | Added rejection at each boundary and focused tests. |
| Operations | Backup retention had an off-by-one error, and backup, restore, upgrade, and uninstall needed stronger failure handling. | Corrected retention and added operational failure checks. Backup and restore now select managed tenant volumes explicitly. |
| Documentation | Several feature and operational claims exceeded what was verified, and an end-to-end script assumed a specific live server. | Clarified scope and security limits, documented environment variables, and made end-to-end targets explicit. |
| Build context | Local keys and generated files could be included in Docker build contexts. | Added root and dashboard `.dockerignore` rules and expanded Git ignore rules. |

## Verification

- Dashboard lint, type check, 43 component tests, and production build passed locally.
- Vet and tests passed locally across all 25 Go workspace modules after a pagination test was corrected and rerun. Focused race tests passed for the seven packages affected by the backend changes. CI runs the full workspace race suite.
- Docker Compose variants and environment contract checks passed locally. `bash scripts/tests/operations.sh` passed.
- `actionlint` and `git diff --check` passed locally. The Markdown links in the root, documentation, and service README files resolve locally.
- `npm audit --omit=dev` reported no production dependency findings after the update.

## Remaining validation

- Run GitHub Actions on a pull request; local Windows checks cannot run the Linux Docker image matrix.
- Run the black-box and UI end-to-end suites against a disposable deployment before treating installation, rollback, isolation, and multi-server behavior as validated.
- Review the vulnerability scanner result in CI. The local Windows source scan fails while parsing Go 1.27 standard-library syntax, so CI scans compiled production binaries with Go 1.27.5 instead.
- Naming and logo decisions are pending maintainer approval. Keep the current package paths and published references until that decision is made.

See [feature status](FEATURE_STATUS.md) for the evidence behind individual product claims and [testing](TESTING.md) for the commands.
