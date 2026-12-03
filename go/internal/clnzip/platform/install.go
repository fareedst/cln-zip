package platform

import (
	"io"
	"os"
	"path/filepath"

	clnziperrors "github.com/fareedst/cln-zip/go/internal/clnzip/errors"
)

// InstallArchive replaces sourcePath contents with staged archive bytes safely.
func InstallArchive(sourcePath, stagePath string, original os.FileInfo) error {
	dir := filepath.Dir(sourcePath)
	replacement, err := os.CreateTemp(dir, ".replacement.*")
	if err != nil {
		return err
	}
	replacementPath := replacement.Name()
	_ = replacement.Close()

	if err := CopyMetadataTemplate(sourcePath, replacementPath); err != nil {
		_ = os.Remove(replacementPath)
		return clnziperrors.NewSafetyError("%s", err.Error())
	}

	if err := overwriteFile(replacementPath, stagePath, original); err != nil {
		_ = os.Remove(replacementPath)
		return err
	}
	if err := verifyReplacement(replacementPath, stagePath, original); err != nil {
		_ = os.Remove(replacementPath)
		return err
	}
	if err := os.Rename(replacementPath, sourcePath); err != nil {
		_ = os.Remove(replacementPath)
		return err
	}
	syncDirectory(dir)
	return nil
}

func overwriteFile(replacementPath, stagePath string, original os.FileInfo) error {
	dest, err := os.OpenFile(replacementPath, os.O_WRONLY|os.O_TRUNC, 0)
	if err != nil {
		return clnziperrors.NewSafetyError("%s", err.Error())
	}
	defer dest.Close()

	src, err := os.Open(stagePath)
	if err != nil {
		return err
	}
	defer src.Close()

	if _, err := io.Copy(dest, src); err != nil {
		return err
	}
	if err := dest.Sync(); err != nil {
		return err
	}
	atime := original.ModTime()
	mtime := original.ModTime()
	return os.Chtimes(replacementPath, atime, mtime)
}

func verifyReplacement(replacementPath, stagePath string, original os.FileInfo) error {
	info, err := os.Lstat(replacementPath)
	if err != nil {
		return clnziperrors.NewSafetyError("%s", err.Error())
	}
	if !info.Mode().IsRegular() {
		return clnziperrors.NewSafetyError("replacement is not a regular file")
	}
	stageInfo, err := os.Stat(stagePath)
	if err != nil {
		return err
	}
	if info.Size() != stageInfo.Size() {
		return clnziperrors.NewSafetyError("replacement size is incorrect")
	}
	if info.Mode().Perm() != original.Mode().Perm() {
		return clnziperrors.NewSafetyError("replacement mode changed")
	}
	return nil
}

func syncDirectory(dir string) {
	f, err := os.Open(dir)
	if err != nil {
		return
	}
	defer f.Close()
	_ = f.Sync()
}