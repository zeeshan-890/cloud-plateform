module github.com/zeeshan-890/cloudperch/services/worker

go 1.27

require (
	github.com/alicebob/miniredis/v2 v2.32.1
	github.com/zeeshan-890/cloudperch/packages/events v0.0.0
	github.com/zeeshan-890/cloudperch/packages/go-common v0.0.0
	github.com/redis/go-redis/v9 v9.7.3
	gopkg.in/yaml.v3 v3.0.1
)

require (
	github.com/alicebob/gopher-json v0.0.0-20200520072559-a9ecdc9d1d3a // indirect
	github.com/cespare/xxhash/v2 v2.2.0 // indirect
	github.com/dgryski/go-rendezvous v0.0.0-20200823014737-9f7001d12a5f // indirect
	github.com/golang-jwt/jwt/v5 v5.2.2 // indirect
	github.com/google/uuid v1.6.0 // indirect
	github.com/yuin/gopher-lua v1.1.1 // indirect
)

replace github.com/zeeshan-890/cloudperch/packages/go-common => ../../packages/go-common

replace github.com/zeeshan-890/cloudperch/packages/events => ../../packages/events
