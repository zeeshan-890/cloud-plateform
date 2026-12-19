package config

import (
	"os"
	"path/filepath"
	"testing"
)

func TestDirPrefersNewLocationAndKeepsOldLogin(t *testing.T) {
	home := t.TempDir()
	t.Setenv("HOME", home)
	t.Setenv("USERPROFILE", home)
	t.Setenv("PERCH_CONFIG_DIR", "")
	t.Setenv("JP_CONFIG_DIR", "")

	want := func(name string) {
		t.Helper()
		got, err := Dir()
		if err != nil {
			t.Fatal(err)
		}
		if got != filepath.Join(home, name) {
			t.Fatalf("Dir() = %s, want %s", got, filepath.Join(home, name))
		}
	}
	want(".perch")

	if err := os.MkdirAll(filepath.Join(home, ".jp"), 0o700); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(home, ".jp", FileName), []byte("{}"), 0o600); err != nil {
		t.Fatal(err)
	}
	want(".jp")

	if err := os.MkdirAll(filepath.Join(home, ".perch"), 0o700); err != nil {
		t.Fatal(err)
	}
	want(".perch")
}
