# Development

## Prerequisites

Start with [CONTRIBUTING.md](../CONTRIBUTING.md). Install Git and the tools needed for your change.

* Backend or CLI work uses Go 1.27 to match CI. Race tests also need CGO and a C compiler.
* Dashboard work uses Node.js 22 and npm. Run `npm ci` in `apps/dashboard` first.
* Running the stack needs Docker with Compose v2 and Buildx. Use Bash 4+ for the shell scripts or the PowerShell helpers on Windows.

## Repository

* `go.work` lists 25 modules including the CLI, `packages/events`, `packages/go-common`, 21 Compose services and
  `services/node`. The node agent builds from `./cmd/node` and ships in the gateway image for additional servers.
  The `e2e` module runs separately with `GOWORK=off`. The platform services use `go-common` via
  `replace ../../packages/go-common`, which is also what makes `GOWORK=off go build` (the Dockerfile) work.
* Dashboard: Next.js static export (`apps/dashboard`), served by nginx; `/api` is proxied to the gateway by Traefik (and by nginx as a fallback).
* Shared conventions: errors are `{"error":{"code","message"}}`; `/internal/*` routes are wrapped by `internalauth.Require`;
  service-to-service HTTP uses `internalauth.NewClient`; project permissions use `membership.RequireArea`. Signed clients refuse redirects.
  `httpx.Decode` accepts one JSON value and caps the entire body at 1 MiB including whitespace. Use `DecodeLimit` for a different cap.

## Run the stack locally

Use a separate development checkout and a disposable Docker engine. The dev configuration contains public test credentials. The helper also
reads a root `.env` if one exists. Never use this mode on a production host. On Linux, set `DOCKER_GID` to
the group ID of the Docker socket if the worker or runtime cannot open it.

```bash
scripts/jp-up.sh --dev --wait          # whole stack, dev defaults, datastores on 127.0.0.1 (see infra/compose/docker-compose.dev.yml)
scripts/jp-up.sh --dev --monitoring    # optional monitoring
JP_DEV=1 scripts/jp-compose.sh logs -f gateway
```

For hot reload, leave the stack running and start Next.js in another terminal. Port 5173 is allowed by
the default development CORS configuration and leaves port 3000 available for the packaged dashboard.

```bash
cd apps/dashboard
npm ci
NEXT_PUBLIC_API_URL=http://localhost:8000/api/v1 npm run dev -- --port 5173
```

Open `http://localhost:5173`. See [Testing](TESTING.md) for running checks without a live stack.

To stop the stack and keep its volumes, run `JP_DEV=1 scripts/jp-compose.sh --profile monitoring down` from the repository root.

On Windows use `.\install.ps1` (generates a `.env`, starts the dev stack) and `.\scripts\jp-up.ps1 -Dev`.

## Adding things

* **A service:** `services/<name>` with its own `go.mod` (`replace` to `packages/go-common`), `cmd/main.go`, `migrations/`, `GET /healthz`,
  add it to `go.work`, to `infra/compose/docker-compose.yml` (anchors `*go`, `*env-common`, `*env-data`, `*env-urls`) and a route in `services/gateway/internal/gateway/routes.go`. Update the image matrices in `.github/workflows` when shipping a new image.
  `scripts/verify-env.sh` fails if the service reads env vars compose does not set.
* **A migration:** add `NNN_name.sql` to the service's `migrations/` (forward-only; applied at start).
* **An add-on:** add an entry to the catalog (`services/addon/internal/catalog`) or drop JSON into `ADDON_CATALOG_DIR`; see [ADDONS.md](ADDONS.md).
* **A CLI command:** `apps/cli/cmd/<name>.go`.
* **Environment variable:** read it in Go, pass it in compose, document it above its line in `.env.example`, then
  `scripts/gen-env-docs.sh > docs/ENVIRONMENT.md`.

## Building images by hand

```bash
docker buildx build -f infra/docker/Dockerfile.service --build-arg SERVICE=gateway --platform linux/amd64,linux/arm64 .
docker buildx build -f infra/docker/Dockerfile.worker --platform linux/amd64,linux/arm64 .
```
