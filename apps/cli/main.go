package main

import (
	"os"

	"github.com/zeeshan-890/cloudperch/apps/cli/cmd"
)

func main() {
	if err := cmd.Execute(); err != nil {
		os.Exit(1)
	}
}
