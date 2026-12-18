# Testing

## Unit and package tests

Every service is its own Go module listed in `go.work`. **`go test ./services/...` from the repo root does not work** with a
workspace of many modules; run per module (this is exactly what CI does):

```bash
scripts/test-all.sh            # go vet + go test -race for every module in go.work   (Windows: scripts\test-all.ps1)
scripts/test-all.sh --short    # without -race (no CGO needed)
cd services/domain && go test ./...        # one module
```

`-race` needs CGO (gcc). Tests use `httptest` and fake upstreams; they need no Docker, Postgres or Redis.

The dashboard unit tests use Vitest and jsdom. They need no running stack.

```bash
cd apps/dashboard
npm ci
npm run lint
npm run typecheck
npm test
npm run build
```

## Static checks (CI: `.github/workflows/ci.yml`)

| Job | Command |
|---|---|
| gofmt | `gofmt -l apps packages services e2e` must print nothing |
| vet + race tests | loop above |
| standalone build | each service builds with `GOWORK=off` (as in the Dockerfile) |
| govulncheck | Go vulnerability scan of the workspace modules |
| compose | `docker compose config` for prod, dev, e2e, sizing tiers; fails if prod has insecure defaults or a datastore bound publicly |
| env contract | `scripts/verify-env.sh` - every env var read by Go code is passed to that service in compose and documented in `.env.example` |
| shell / PowerShell | `shellcheck`, `bash -n`, PowerShell parser |
| known hosts | `infra/docker/github_known_hosts` equals `https://api.github.com/meta` |
| images | Dockerfiles build (amd64); release builds amd64+arm64 |

## End-to-end tests

Use a disposable installation. These tests create and remove accounts, projects, containers and volumes.
The UI and Go suites can share an administrator if you set the same email and password for both.
If `BOOTSTRAP_TOKEN` is set, create the administrator through setup before running either suite.
In Bash, read a unique test password without adding it to shell history.

```bash
export E2E_ADMIN_EMAIL=admin@e2e.test
read -r -s -p "Disposable test administrator password: " E2E_ADMIN_PASSWORD
export E2E_ADMIN_PASSWORD
```

Run the browser suite from the repository root against the test dashboard.

```bash
cd apps/dashboard
npm ci
npx playwright install chromium
BASE_URL=http://localhost:3000 npm run e2e
```

The browser suite requires `E2E_ADMIN_PASSWORD`. Keep traces, screenshots and reports private because they
can contain application data. Unset the credentials after testing with `unset E2E_ADMIN_EMAIL E2E_ADMIN_PASSWORD`.

### Go integration suite

From the repository root, replace the sample server and optional SSH alias with your test installation.
[The suite guide](../e2e/README.md) lists prerequisites and cleanup behavior.

`e2e/` is a separate Go module (not in `go.work`) that drives a **deployed** platform over HTTP and, optionally, SSH:

```bash
cd e2e
E2E_BASE_URL=http://test.example.org:3000 E2E_SSH=test-host ./run.sh
```

Variables: `E2E_BASE_URL` (required by `run.sh`, direct Go tests skip when unset), `E2E_SSH`, `E2E_EDGE_HOST`/`E2E_EDGE_PORT` (Traefik, to test `Host:` routing),
`E2E_ROOT_DOMAIN`, `E2E_ADMIN_EMAIL`, `E2E_ADMIN_PASSWORD`. Use a fresh target or a dedicated test admin.
Start the test installation with the e2e override before running DNS tests. Run these commands on the test server from the checkout root.

```bash
scripts/jp-up.sh --e2e                       # adds the CoreDNS test server, DNS_RESOLVER=dns:53 on the domain service
TEST_TOKEN=replace-with-test-challenge
scripts/e2e-dns.sh set _jp-challenge.shop.e2e.test TXT "jp-verify=$TEST_TOKEN"
scripts/e2e-dns.sh show
dig -p 5353 @127.0.0.1 TXT _jp-challenge.shop.e2e.test
scripts/e2e-dns.sh del _jp-challenge.shop.e2e.test
```

Zone files live in `infra/e2e/dns/zones/db.<zone>`; CoreDNS rescans every 2 seconds and each edit bumps the SOA serial.
The suite builds public GitHub repositories (no git server is run). Fixture apps are under `e2e/fixtures`.

## Local stack smoke test

```bash
scripts/jp-up.sh --dev --wait       # dev defaults from infra/compose/dev.env
curl -fsS http://127.0.0.1:8000/healthz
```
