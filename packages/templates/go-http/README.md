# CloudPerch Go HTTP starter

Minimal Go service scaffolded by `perch init --runtime go`.

## Run locally

```bash
go run .
# GET http://localhost:8080/healthz
```

## Deploy with perch

```bash
perch login
perch org use <slug>
perch apply --project <project-id>
perch deploy --project <project-id>
```

Provision add-ons (Redis, Postgres, …) from the dashboard **Add-ons** page or `perch addon create`.
