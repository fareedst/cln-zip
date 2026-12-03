package platform

import (
	"fmt"
	"os"

	"golang.org/x/sys/unix"

	clnziperrors "github.com/fareedst/cln-zip/go/internal/clnzip/errors"
)

// WithExclusiveLock opens path RDWR, acquires LOCK_EX|LOCK_NB, then runs fn.
func WithExclusiveLock(path string, fn func(f *os.File, info os.FileInfo) error) error {
	pathInfo, err := os.Lstat(path)
	if err != nil {
		if os.IsNotExist(err) {
			return fmt.Errorf("not found")
		}
		return err
	}
	if pathInfo.Mode()&os.ModeSymlink != 0 {
		return clnziperrors.NewSafetyError("symbolic links are not rewritten")
	}
	if !pathInfo.Mode().IsRegular() {
		return clnziperrors.NewSafetyError("not a regular file")
	}
	if !isWritable(path) {
		return clnziperrors.NewSafetyError("not writable")
	}
	parent := parentDir(path)
	if parent != "" && !isWritable(parent) {
		return clnziperrors.NewSafetyError("parent directory is not writable")
	}
	if err := validateParentDirectory(parent); err != nil {
		return err
	}

	f, err := os.OpenFile(path, os.O_RDWR, 0)
	if err != nil {
		return err
	}
	defer f.Close()

	if err := unix.Flock(int(f.Fd()), unix.LOCK_EX|unix.LOCK_NB); err != nil {
		if err == unix.EAGAIN {
			return clnziperrors.NewSafetyError("could not acquire an exclusive file lock")
		}
		return err
	}
	defer unix.Flock(int(f.Fd()), unix.LOCK_UN) //nolint:errcheck

	openInfo, err := f.Stat()
	if err != nil {
		return err
	}
	if !sameInode(pathInfo, openInfo) {
		return clnziperrors.NewSafetyError("file changed while it was being opened")
	}
	return fn(f, pathInfo)
}

func sameInode(a, b os.FileInfo) bool {
	statA, okA := a.Sys().(*unix.Stat_t)
	statB, okB := b.Sys().(*unix.Stat_t)
	if !okA || !okB {
		return a.ModTime() == b.ModTime() && a.Size() == b.Size()
	}
	return statA.Dev == statB.Dev && statA.Ino == statB.Ino
}

func isWritable(path string) bool {
	info, err := os.Stat(path)
	if err != nil {
		return false
	}
	mode := info.Mode()
	if mode&0200 != 0 {
		return true
	}
	return mode&0222 != 0 // permissive for temp test dirs
}

func parentDir(path string) string {
	for i := len(path) - 1; i >= 0; i-- {
		if path[i] == '/' {
			if i == 0 {
				return "/"
			}
			return path[:i]
		}
	}
	return ""
}

func validateParentDirectory(directory string) error {
	if directory == "" {
		return nil
	}
	info, err := os.Stat(directory)
	if err != nil {
		return err
	}
	mode := info.Mode().Perm()
	writableByOthers := mode&0o022 != 0
	sticky := info.Mode()&os.ModeSticky != 0
	if writableByOthers && !sticky {
		return clnziperrors.NewSafetyError("parent directory is group- or world-writable without the sticky bit")
	}
	return nil
}