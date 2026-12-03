package zipio

import (
	"archive/zip"
	"bytes"
	"fmt"

	clnziperrors "github.com/fareedst/cln-zip/go/internal/clnzip/errors"
)

// EntrySignature captures fields used to verify a retained ZIP entry.
type EntrySignature struct {
	Name             string
	CRC32            uint32
	Size             uint64
	CompressedSize   uint64
	CompressionMethod uint16
	Comment          []byte
}

// SignaturesForKept returns signatures for entries that satisfy keep(name).
func SignaturesForKept(sourcePath string, keep func(name string) bool) ([]EntrySignature, error) {
	r, err := zip.OpenReader(sourcePath)
	if err != nil {
		return nil, err
	}
	defer r.Close()
	var out []EntrySignature
	for _, f := range r.File {
		if !keep(f.Name) {
			continue
		}
		out = append(out, SignatureFromFile(f))
	}
	return out, nil
}

// SignatureFromFile builds a signature from an archive/zip file header.
func SignatureFromFile(f *zip.File) EntrySignature {
	return EntrySignature{
		Name:              f.Name,
		CRC32:             f.CRC32,
		Size:              f.UncompressedSize64,
		CompressedSize:    f.CompressedSize64,
		CompressionMethod: f.Method,
		Comment:           []byte(f.Comment),
	}
}

// ValidateRewrittenArchive checks retained entry bytes match expected signatures.
func ValidateRewrittenArchive(archivePath string, expected []EntrySignature, expectedComment string) error {
	r, err := zip.OpenReader(archivePath)
	if err != nil {
		return err
	}
	defer r.Close()

	actual := make([]EntrySignature, 0, len(r.File))
	for _, f := range r.File {
		actual = append(actual, SignatureFromFile(f))
	}
	if len(actual) != len(expected) {
		return clnziperrors.NewSafetyError("rewritten ZIP entries do not match the retained source entries")
	}
	for i := range expected {
		if !signaturesEqual(expected[i], actual[i]) {
			return clnziperrors.NewSafetyError("rewritten ZIP entries do not match the retained source entries")
		}
	}
	if r.Comment != expectedComment {
		return clnziperrors.NewSafetyError("rewritten ZIP comment does not match the source ZIP comment")
	}
	return nil
}

func signaturesEqual(a, b EntrySignature) bool {
	return a.Name == b.Name &&
		a.CRC32 == b.CRC32 &&
		a.Size == b.Size &&
		a.CompressedSize == b.CompressedSize &&
		a.CompressionMethod == b.CompressionMethod &&
		bytes.Equal(a.Comment, b.Comment)
}

// SourceComment reads the archive comment from sourcePath.
func SourceComment(sourcePath string) (string, error) {
	r, err := zip.OpenReader(sourcePath)
	if err != nil {
		return "", err
	}
	defer r.Close()
	return r.Comment, nil
}

// AssertRawSizesUnchanged ensures compressed sizes for kept names are unchanged.
func AssertRawSizesUnchanged(beforePath, afterPath string, keptNames map[string]struct{}) error {
	before, err := zip.OpenReader(beforePath)
	if err != nil {
		return err
	}
	defer before.Close()
	after, err := zip.OpenReader(afterPath)
	if err != nil {
		return err
	}
	defer after.Close()

	beforeMap := map[string]uint64{}
	for _, f := range before.File {
		if _, ok := keptNames[f.Name]; ok {
			beforeMap[f.Name] = f.CompressedSize64
		}
	}
	for _, f := range after.File {
		want, ok := beforeMap[f.Name]
		if !ok {
			continue
		}
		if f.CompressedSize64 != want {
			return fmt.Errorf("compressed size drift for %q", f.Name)
		}
	}
	return nil
}