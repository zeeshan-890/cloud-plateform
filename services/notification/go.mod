module github.com/zeeshan-890/cloudperch/services/notification

go 1.27

require github.com/zeeshan-890/cloudperch/packages/go-common v0.0.0

require (
	github.com/golang-jwt/jwt/v5 v5.2.2 // indirect
	github.com/google/uuid v1.6.0 // indirect
)

replace github.com/zeeshan-890/cloudperch/packages/go-common => ../../packages/go-common
