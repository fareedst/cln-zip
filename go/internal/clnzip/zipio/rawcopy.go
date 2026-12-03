// Package zipio implements raw ZIP entry copy without recompression.
// [IMPL-CLN_ZIP_ZIP_IO_GO] [ARCH-CLN_ZIP_ZIP_IO_GO] [REQ-CLN_ZIP_SAFE_REPLACE]
package zipio

import (
	"archive/zip"
	"fmt"
	"io"
	"os"

	clnziperrors "github.com/fareedst/cln-zip/go/internal/clnzip/errors"
)

// RawCopyKept writes kept entries from sourcePath into dest using CreateRaw/OpenRaw.
func RawCopyKept(sourcePath string, dest io.Writer, keep func(name string) bool) error {
	src, err := zip.OpenReader(sourcePath)
	if err != nil {
		return err
	}
	defer src.Close()

	zw := zip.NewWriter(dest)
	for _, f := range src.File {
		if f.Flags&0x1 != 0 {
			return clnziperrors.NewSafetyError("encrypted ZIP entries are not rewritten")
		}
		if !keep(f.Name) {
			continue
		}
		header := f.FileHeader
		w, err := zw.CreateRaw(&header)
		if err != nil {
			return fmt.Errorf("copy entry %q: %w", f.Name, err)
		}
		rc, err := f.OpenRaw()
		if err != nil {
			return fmt.Errorf("open raw %q: %w", f.Name, err)
		}
		if _, err := io.Copy(w, rc); err != nil {
			return fmt.Errorf("copy raw %q: %w", f.Name, err)
		}
	}
	zw.SetComment(src.Comment)
	return zw.Close()
}

// ZipEntryNames returns sorted entry names in a ZIP.
func ZipEntryNames(path string) ([]string, error) {
	r, err := zip.OpenReader(path)
	if err != nil {
		return nil, err
	}
	defer r.Close()
	names := make([]string, 0, len(r.File))
	for _, f := range r.File {
		names = append(names, f.Name)
	}
	return names, nil
}

// FileSize returns the size of a regular file.
func FileSize(path string) (int64, error) {
	info, err := os.Stat(path)
	if err != nil {
		return 0, err
	}
	return info.Size(), nil
}