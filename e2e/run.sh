#!/usr/bin/env bash
# Run the CloudPerch black-box end-to-end suite against a deployed platform.
#
#   E2E_BASE_URL=http://test.example.org E2E_SSH=test-host ./run.sh            # everything
#   ./run.sh -run 'TestAuth|TestUsers'                                        # subset (extra args go to `go test`)
#
# See README.md for the full list of environment variables.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

export GOWORK=off
: "${E2E_BASE_URL:?Set E2E_BASE_URL to a disposable test installation (see e2e/README.md)}"

if [[ "${E2E_VET:-1}" == "1" ]]; then
  go vet ./...
fi

exec go test -v -count=1 -timeout "${E2E_TIMEOUT:-90m}" "$@" ./...
