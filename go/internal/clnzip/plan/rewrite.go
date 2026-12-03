// Package plan builds read-only rewrite plans before ZIP mutation.
// [IMPL-CLN_ZIP_ENTRY_CLASSIFIER_GO] [ARCH-CLN_ZIP_ARCHIVE_PROBE_GO] [REQ-CLN_ZIP_LIBRARY_API]
package plan

import (
	"archive/zip"
	"os"
	"strings"

	"github.com/fareedst/cln-zip/go/internal/clnzip/classify"
	clnziperrors "github.com/fareedst/cln-zip/go/internal/clnzip/errors"
)

// Result is a read-only rewrite plan summary.
type Result struct {
	Changed      bool
	Removed      int
	Kept         int
	RemovedNames []string
}

// Pruner is the minimal classifier surface for planning.
type Pruner interface {
	Prune(entryName string) bool
}

// Build inspects sourcePath and partitions entries without writing.
func Build(sourcePath string, classifier Pruner) (*Result, error) {
	info, err := os.Lstat(sourcePath)
	if err != nil {
		return nil, err
	}
	if info.Mode()&os.ModeSymlink != 0 {
		return nil, clnziperrors.NewSafetyError("symbolic links are not rewritten")
	}
	if !info.Mode().IsRegular() {
		return nil, clnziperrors.NewSafetyError("not a regular file")
	}

	r, err := zip.OpenReader(sourcePath)
	if err != nil {
		return nil, err
	}
	defer r.Close()

	entries := r.File
	for _, entry := range entries {
		if strings.ContainsRune(entry.Name, 0) {
			return nil, clnziperrors.NewSafetyError("ZIP entry name contains a NUL byte")
		}
		if entry.Flags&0x1 != 0 {
			return nil, clnziperrors.NewSafetyError("encrypted ZIP entries are not rewritten")
		}
	}

	var kept, removed []string
	for _, entry := range entries {
		if classifier.Prune(entry.Name) {
			removed = append(removed, entry.Name)
		} else {
			kept = append(kept, entry.Name)
		}
	}

	if len(removed) == 0 {
		return &Result{
			Changed:      false,
			Removed:      0,
			Kept:         len(kept),
			RemovedNames: nil,
		}, nil
	}

	return &Result{
		Changed:      true,
		Removed:      len(removed),
		Kept:         len(kept),
		RemovedNames: removed,
	}, nil
}

// BuildWithClassifier uses a concrete classify.Classifier.
func BuildWithClassifier(sourcePath string, classifier *classify.Classifier) (*Result, error) {
	return Build(sourcePath, classifier)
}