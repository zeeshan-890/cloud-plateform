package cmd

import (
	"fmt"
	"os"

	"github.com/spf13/cobra"

	"github.com/zeeshan-890/cloudperch/apps/cli/internal/api"
	"github.com/zeeshan-890/cloudperch/apps/cli/internal/config"
)

var rootCmd = &cobra.Command{
	Use:           "perch",
	Short:         "perch - CloudPerch CLI",
	Long:          "perch is the command-line interface for CloudPerch.",
	SilenceUsage:  true,
	SilenceErrors: true,
}

func Execute() error {
	if err := rootCmd.Execute(); err != nil {
		fmt.Fprintln(os.Stderr, "Error:", err)
		return err
	}
	return nil
}

func init() {
	rootCmd.AddCommand(
		loginCmd,
		logoutCmd,
		whoamiCmd,
		orgsCmd,
		orgCmd,
		projectsCmd,
		initCmd,
		configCmd,
	)
}

func loadConfig() (*config.Config, error) {
	return config.Load()
}

func newClient() (*api.Client, *config.Config, error) {
	cfg, err := loadConfig()
	if err != nil {
		return nil, nil, err
	}
	return api.New(cfg), cfg, nil
}

func requireLogin(cfg *config.Config) error {
	if cfg.AccessToken == "" {
		return fmt.Errorf("not logged in; run `perch login`")
	}
	return nil
}
