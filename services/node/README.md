# Node agent

The optional node agent lets the control plane run a project's containers on another Docker host.
The gateway image includes Linux builds for amd64 and arm64. Use the dashboard join command on the
target host as described in [Multiple servers](../../docs/MULTI_SERVER.md).

* The join script installs `jp-node-agent.service` and a private `/etc/jp-node-agent.env`.
* `NODE_LISTEN` sets the agent's HTTP listener. The join command supplies a private address. When
  started manually without this setting, the agent listens on all interfaces on TCP 2377.
* `NODE_TOKEN` must contain at least 32 characters. Treat the token as a privileged credential and
  limit access to the control plane on a trusted network. Docker requests use `DOCKER_SOCKET` (default
  `/var/run/docker.sock`). The allow-list and container creation checks are in `internal/agent/policy.go`.
* With `NODE_REGISTRY_UPSTREAM` set, the TCP forwarder listens at `NODE_REGISTRY_LISTEN`
  (default `127.0.0.1:5000`) and connects to the control plane registry.

From this directory, run `go test ./...` to check the agent or `go build ./cmd/node` to build it.
