package main

import (
	"fmt"
	"log/slog"
	"net/http"
	"os"

	"github.com/imperialcoal/portfolio-system/builder/internal/config"
	"github.com/imperialcoal/portfolio-system/builder/internal/server"
	"github.com/joho/godotenv"
)

func main() {
	if err := godotenv.Load(); err != nil {
		slog.Info("no .env file found, using environment variables")
	}

	cfg, err := config.Load()
	if err != nil {
		slog.Error("failed to load config", "error", err)
		os.Exit(1)
	}

	srv := server.New(cfg, TemplateFS, StaticFS)

	addr := fmt.Sprintf(":%s", cfg.Port)
	slog.Info("portfolio builder starting", "addr", addr, "env", cfg.Env)

	if err := http.ListenAndServe(addr, srv); err != nil {
		slog.Error("server failed", "error", err)
		os.Exit(1)
	}
}
