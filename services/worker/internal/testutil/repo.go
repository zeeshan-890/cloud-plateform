// Package testutil provides helpers for local Git fixtures.
package testutil

import (
	"net/url"
	"path/filepath"
	"strings"
)

// FileURL turns an absolute fixture path into a file URL. A Windows drive
// letter must be part of the path (file:///C:/...), not the authority.
func FileURL(path string) string {
	p := "/" + strings.TrimPrefix(filepath.ToSlash(path), "/")
	return (&url.URL{Scheme: "file", Path: p}).String()
}
