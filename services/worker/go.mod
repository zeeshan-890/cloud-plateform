module github.com/jp-cloud/worker

go 1.27

require (
	github.com/alicebob/miniredis/v2 v2.41.0
	github.com/jp-cloud/events v0.0.0
	github.com/jp-cloud/go-common v0.0.0
	github.com/redis/go-redis/v9 v9.24.1
	gopkg.in/yaml.v3 v3.0.1
)

require (
	github.com/cespare/xxhash/v2 v2.3.0 // indirect
	github.com/golang-jwt/jwt/v5 v5.4.0 // indirect
	github.com/google/uuid v1.6.0 // indirect
	github.com/yuin/gopher-lua v1.1.1 // indirect
	go.uber.org/atomic v1.12.0 // indirect
	golang.org/x/sys v0.50.0 // indirect
)

replace github.com/jp-cloud/go-common => ../../packages/go-common

replace github.com/jp-cloud/events => ../../packages/events
