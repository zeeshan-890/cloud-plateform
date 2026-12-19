# Contributing to CloudPerch

Thanks for helping improve CloudPerch. Bug reports, documentation fixes, tests, and code changes are welcome.

## Start here

Read the [README](README.md) for the project scope, [development guide](docs/DEVELOPMENT.md) for the architecture and local stack, and [security model](docs/SECURITY.md) before changing deployment or tenant isolation code. Check existing issues before opening a new one. If you want to propose a substantial change, open an issue describing the behavior and tradeoffs first.

## Find something to work on

Look for issues labelled [`good first issue`](https://github.com/zeeshan-890/cloud-plateform/labels/good%20first%20issue) or [`help wanted`](https://github.com/zeeshan-890/cloud-plateform/labels/help%20wanted), or pick an item from the [roadmap](docs/ROADMAP.md) and open an issue for it. Comment on an issue before starting so two people do not do the same work. [Governance](GOVERNANCE.md) explains how decisions are made.

## Set up a development environment

Use Git, Go 1.27, Node.js 22, and Docker with Compose v2. On Windows, use Git Bash or WSL for shell scripts. The dashboard is under `apps/dashboard` and Go modules are listed in `go.work`. The `e2e` module is separate.

```bash
git clone https://github.com/zeeshan-890/cloud-plateform.git
cd cloud-plateform
cd apps/dashboard && npm ci && cd ../..
scripts/jp-up.sh --dev --wait
```

The local stack uses documented development credentials and should stay on a developer machine. Do not use them for an internet-facing install. See [development](docs/DEVELOPMENT.md) for other workflows.

## Verify a change

Run the checks relevant to your changes. CI runs the full set.

```bash
scripts/test-all.sh
cd apps/dashboard && npm run lint && npm run typecheck && npm test && npm run build
```

For Go changes, run `gofmt -w` on changed files. For environment changes, update `.env.example` and run `scripts/verify-env.sh` and `scripts/gen-env-docs.sh > docs/ENVIRONMENT.md`. For deployment and backup scripts, run `bash scripts/tests/operations.sh`. The [testing guide](docs/TESTING.md) explains the checks and the separate end-to-end suite. That suite requires an explicit disposable target.

## Send a pull request

Fork the repository (collaborators can branch directly), branch from `main` with a short name such as `fix/backup-retention` or `feat/cli-logs`, and write commit subjects in the imperative, for example `fix(gateway): reject trailing JSON`. Add a line under `Unreleased` in [CHANGELOG.md](CHANGELOG.md) for changes users will notice.

AI-assisted contributions are welcome. You are responsible for reading, testing and explaining every line you submit; coding agents should follow [AGENTS.md](AGENTS.md).

Create a focused branch, describe the problem and solution, and link the relevant issue. Include evidence for behavior changes such as a test or a reproducible manual check. Update documentation and `docs/FEATURE_STATUS.md` when a user-visible claim changes. Keep PRs focused so reviewers can inspect security-sensitive changes carefully.

Never commit tokens, private keys, `.env`, backups, or customer data. Review `git status` before pushing. Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

By contributing, you agree that your contribution is licensed under [Apache-2.0](LICENSE).
