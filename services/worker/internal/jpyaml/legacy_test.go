package jpyaml

import (
	"os"
	"path/filepath"
	"testing"
)

func TestLoadReadsOldAndNewManifestNames(t *testing.T) {
	dir := t.TempDir()
	write := func(name, body string) {
		t.Helper()
		if err := os.WriteFile(filepath.Join(dir, name), []byte(body), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	runtime := func() string {
		t.Helper()
		c, err := Load(dir)
		if err != nil {
			t.Fatal(err)
		}
		return c.Runtime
	}
	write("jp.yaml", "runtime: python\n")
	if got := runtime(); got != "python" {
		t.Fatalf("jp.yaml ignored: runtime %q", got)
	}
	write("perch.yaml", "runtime: go\n")
	if got := runtime(); got != "go" {
		t.Fatalf("perch.yaml must win: runtime %q", got)
	}
}
