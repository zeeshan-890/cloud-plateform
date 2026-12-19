package config

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
)

const (
	DefaultAPIURL = "http://localhost:8000/api/v1"
	DirName       = ".perch"
	legacyDirName = ".jp" // used before the rename
	FileName      = "config.json"
)

// Config is persisted to ~/.perch/config.json (or PERCH_CONFIG_DIR). The pre-rename
// JP_CONFIG_DIR and ~/.jp are still honoured so existing logins keep working.
type Config struct {
	AccessToken  string `json:"access_token"`
	RefreshToken string `json:"refresh_token"`
	APIURL       string `json:"api_url"`
	CurrentOrgID string `json:"current_org_id"`
}

func Dir() (string, error) {
	for _, env := range []string{"PERCH_CONFIG_DIR", "JP_CONFIG_DIR"} {
		if override := os.Getenv(env); override != "" {
			return override, nil
		}
	}
	home, err := os.UserHomeDir()
	if err != nil {
		return "", fmt.Errorf("resolve home directory: %w", err)
	}
	dir := filepath.Join(home, DirName)
	if _, err := os.Stat(dir); errors.Is(err, os.ErrNotExist) {
		legacy := filepath.Join(home, legacyDirName)
		if _, err := os.Stat(filepath.Join(legacy, FileName)); err == nil {
			return legacy, nil
		}
	}
	return dir, nil
}

func Path() (string, error) {
	dir, err := Dir()
	if err != nil {
		return "", err
	}
	return filepath.Join(dir, FileName), nil
}

func Default() *Config {
	return &Config{APIURL: DefaultAPIURL}
}

func Load() (*Config, error) {
	path, err := Path()
	if err != nil {
		return nil, err
	}
	data, err := os.ReadFile(path)
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			return Default(), nil
		}
		return nil, fmt.Errorf("read config: %w", err)
	}
	cfg := Default()
	if err := json.Unmarshal(data, cfg); err != nil {
		return nil, fmt.Errorf("parse config: %w", err)
	}
	if cfg.APIURL == "" {
		cfg.APIURL = DefaultAPIURL
	}
	return cfg, nil
}

func Save(cfg *Config) error {
	dir, err := Dir()
	if err != nil {
		return err
	}
	if err := os.MkdirAll(dir, 0o700); err != nil {
		return fmt.Errorf("create config dir: %w", err)
	}
	path, err := Path()
	if err != nil {
		return err
	}
	data, err := json.MarshalIndent(cfg, "", "  ")
	if err != nil {
		return fmt.Errorf("encode config: %w", err)
	}
	data = append(data, '\n')
	if err := os.WriteFile(path, data, 0o600); err != nil {
		return fmt.Errorf("write config: %w", err)
	}
	return nil
}

func ClearAuth(cfg *Config) {
	cfg.AccessToken = ""
	cfg.RefreshToken = ""
}
