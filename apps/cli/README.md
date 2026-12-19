# perch CLI

Command-line interface for the Cloud Platform.

## Install

Build from source:

```bash
git clone https://github.com/zeeshan-890/cloud-plateform
cd cloud-plateform/apps/cli
go build -o perch .
```

On Windows (PowerShell):

```powershell
cd apps/cli
go build -o perch.exe .
```

Ensure `$(go env GOPATH)/bin` is on your `PATH` if you copy the binary there.

## Configuration

Config is stored at `~/.perch/config.json` (override directory with `PERCH_CONFIG_DIR`).

Fields:

| Field | Description |
|-------|-------------|
| `access_token` | Bearer access token |
| `refresh_token` | Refresh token |
| `api_url` | API base URL (default `http://localhost:8000/api/v1`) |
| `current_org_id` | Active organization for `perch projects` |

```bash
perch config set api-url http://localhost:8000/api/v1
perch config get
```

## Working commands

| Command | Description |
|---------|-------------|
| `perch login` | Interactive email/password login |
| `perch login --token <pat>` | Login with a personal access token |
| `perch logout` | Clear credentials (best-effort server logout) |
| `perch whoami` | Show current user |
| `perch orgs` | List organizations |
| `perch org use <slug\|id>` | Set current organization |
| `perch projects` | List projects in current org |
| `perch init [name]` | Scaffold `perch.yaml` in cwd |
| `perch config set api-url <url>` | Set API base URL |
| `perch config get` | Show config (tokens masked) |

## Stubs (future phases)

These print a clear “requires Phase N” message and exit successfully:

`deploy`, `rollback`, `status`, `logs`, `metrics`, `trace`, `domains`, `env`, `secrets`, `storage`, `db`, `ai`, `builds`

## Examples

```bash
perch config set api-url http://localhost:8000/api/v1
perch login
perch orgs
perch org use acme
perch projects
perch init my-app
```

## Development

```bash
cd apps/cli
go mod tidy
go build -o perch .
./perch --help
```
