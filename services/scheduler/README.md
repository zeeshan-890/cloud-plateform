# scheduler service

Consumes deployment events, asks runtime to start and supervise workloads, fires cron jobs and cleans up expired previews and orphaned images.

## Streams

| Stream | Group | Purpose |
|--------|-------|---------|
| `jp.deploy` | `jp-scheduler` | Start runtime on `deploy.updated` with status `deploying` |
| `jp.cleanup` | `jp-cleanup` | Orphan images + expired preview deploys |
| `jp.jobs` | `jp-jobs` | Cron-triggered runtime jobs |

## Cron API (via gateway `/api/v1`)

- `GET/POST /orgs/{orgId}/projects/{projectId}/cron`
- `DELETE /orgs/{orgId}/projects/{projectId}/cron/{cronId}`
- Expressions: `@hourly`, `@daily`, `@every 5m`, or `M H * * *`

Reading cron schedules requires `runtime:view`. Adding or deleting a schedule requires `runtime:manage`. Schedules are stored in Redis and omitted from platform backups.

| Env | Default |
|-----|---------|
| `PORT` | `8011` |
| `RUNTIME_URL` | `http://runtime:8010` |
| `REGISTRY_URL` | `http://registry-api:8009` |
| `DEPLOYMENT_URL` | `http://deployment:8006` |
| `CLEANUP_INTERVAL` | `1h` |
| `PREVIEW_TTL` | `72h` |
| `ORPHAN_IMAGE_TTL` | `168h` |
