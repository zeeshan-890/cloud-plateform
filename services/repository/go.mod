module github.com/zeeshan-890/cloudperch/services/repository

go 1.27

require (
	github.com/alicebob/miniredis/v2 v2.32.1
	github.com/golang-jwt/jwt/v5 v5.2.2
	github.com/google/uuid v1.6.0
	github.com/jackc/pgx/v5 v5.9.2
	github.com/zeeshan-890/cloudperch/packages/events v0.0.0
	github.com/zeeshan-890/cloudperch/packages/go-common v0.0.0
	github.com/redis/go-redis/v9 v9.7.3
	golang.org/x/crypto v0.31.0
)

require (
	github.com/alicebob/gopher-json v0.0.0-20200520072559-a9ecdc9d1d3a // indirect
	github.com/cespare/xxhash/v2 v2.2.0 // indirect
	github.com/dgryski/go-rendezvous v0.0.0-20200823014737-9f7001d12a5f // indirect
	github.com/jackc/pgpassfile v1.0.0 // indirect
	github.com/jackc/pgservicefile v0.0.0-20240606120523-5a60cdf6a761 // indirect
	github.com/jackc/puddle/v2 v2.2.2 // indirect
	github.com/yuin/gopher-lua v1.1.1 // indirect
	golang.org/x/sync v0.22.0 // indirect
	golang.org/x/sys v0.28.0 // indirect
	golang.org/x/text v0.41.0 // indirect
)

replace github.com/zeeshan-890/cloudperch/packages/go-common => ../../packages/go-common

replace github.com/zeeshan-890/cloudperch/packages/events => ../../packages/events
