# deployment

Deployments (port **8006**).

- Create/list deployments (API + internal from-git webhook path)
- Status: `queued` -> `building` -> `deploying` -> `ready`. A pending deployment can fail or be canceled. A ready deployment can be superseded, stopped or marked failed.
- Rollback creates a new deploy with `rollback_of` set to a previous successful deploy ID
- Enqueues builds via build service
