package main

import (
	"context"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/zeeshan-890/cloudperch/packages/go-common/config"
	jwtutil "github.com/zeeshan-890/cloudperch/packages/go-common/jwt"
	"github.com/zeeshan-890/cloudperch/packages/go-common/logging"
	"github.com/zeeshan-890/cloudperch/packages/go-common/membership"
	"github.com/zeeshan-890/cloudperch/packages/go-common/middleware"
	"github.com/zeeshan-890/cloudperch/packages/go-common/postgres"
	redisx "github.com/zeeshan-890/cloudperch/packages/go-common/redis"
	"github.com/zeeshan-890/cloudperch/services/secret/internal/crypto"
	"github.com/zeeshan-890/cloudperch/services/secret/internal/handlers"
	"github.com/zeeshan-890/cloudperch/services/secret/internal/store"
)

func main() {
	cfg, err := config.Load("8014")
	if err != nil {
		panic(err)
	}
	log := logging.New(cfg.LogLevel)
	ctx := context.Background()

	pool, err := postgres.Connect(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Error("postgres", "err", err)
		os.Exit(1)
	}
	defer pool.Close()

	migDir := os.Getenv("MIGRATIONS_DIR")
	if migDir == "" {
		migDir = "migrations"
	}
	if err := postgres.Migrate(ctx, pool, migDir); err != nil {
		log.Error("migrate", "err", err)
		os.Exit(1)
	}

	rdb, err := redisx.Connect(ctx, cfg.RedisURL)
	if err != nil {
		log.Error("redis", "err", err)
		os.Exit(1)
	}
	defer rdb.Close()

	enc, err := crypto.NewFromEnv()
	if err != nil {
		log.Error("secrets master key rejected", "err", err)
		os.Exit(1)
	}
	masterSet := os.Getenv("SECRETS_MASTER_KEY") != ""
	if !masterSet {
		log.Warn("SECRETS_MASTER_KEY not set: using the development key (refused when JP_ENV=production)")
	}

	jm := jwtutil.NewManager(cfg.JWTSecret, cfg.JWTAccessTTL, cfg.JWTRefreshTTL)
	h := &handlers.Handler{
		Store:  store.New(pool),
		Crypto: enc,
		JWT:    jm,
		Authz:  membership.New(cfg.OrganizationURL, cfg.ProjectURL),
		Redis:  rdb,
	}

	mux := http.NewServeMux()
	h.Routes(mux)
	handler := middleware.Chain(mux, middleware.RequestID, middleware.Logging(log), middleware.CORS(cfg.CORSOrigins))

	srv := &http.Server{Addr: ":" + cfg.HTTPPort, Handler: handler, ReadHeaderTimeout: 10 * time.Second, ReadTimeout: 30 * time.Second, WriteTimeout: 60 * time.Second, IdleTimeout: 120 * time.Second}
	go func() {
		log.Info("secret listening", "port", cfg.HTTPPort, "master_key_configured", masterSet)
		if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			log.Error("server", "err", err)
			os.Exit(1)
		}
	}()

	stop := make(chan os.Signal, 1)
	signal.Notify(stop, syscall.SIGINT, syscall.SIGTERM)
	<-stop
	shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	_ = srv.Shutdown(shutdownCtx)
}
