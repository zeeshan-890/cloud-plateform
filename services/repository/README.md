# Repository service

Port 8005. Connects GitHub repositories to projects, verifies webhook deliveries and requests
deployments. The gateway exposes the public API under `/api/v1`.

## Connections

| Authentication | Source of access |
|---|---|
| `app` | The organization's GitHub App installation. Configure `GITHUB_APP_ID`, `GITHUB_APP_SLUG` and `GITHUB_APP_PRIVATE_KEY` or a readable `GITHUB_APP_PRIVATE_KEY_PATH` inside the service. |
| `token` | A token supplied with the project connection. |
| `deploy_key` | An SSH deploy key for that repository. |
| `none` | A public GitHub repository accessible without credentials. |

The available repositories endpoint lists the organization's installed App repositories. Without an
installation it returns an empty list in direct mode. Developers can still connect a repository by name.
`GITHUB_MODE=stub` is an explicit development setting. Production refuses it.
Compose requires `REPO_ENC_KEY` for storing credentials. Include this key when backing up the installation.

## Webhooks and deployments

A connection has its own webhook URL and one-time secret. `POST /webhooks/github` verifies the delivery
signature and checks for replays. The service handles pushes, pull request previews and teardown, and
GitHub Actions completions for pushes waiting on CI. The deployment service can request commit status
updates via `POST /internal/github/commit-status`.

See [Continuous deployment](../../docs/CONTINUOUS_DEPLOYMENT.md) for webhook setup, monorepo
path filters, production branch selection and the exact conditions for releasing a pending deployment.
