// Package platform implements macOS filesystem boundaries for safe ZIP replace.
// [IMPL-CLN_ZIP_MACOS_BOUNDARY_GO] [ARCH-CLN_ZIP_MACOS_BOUNDARY_GO]
package platform

import (
	"fmt"
	"os"
	"os/exec"
	"runtime"
)

const metadataCopyCommand = "/bin/cp"

// ValidatePruneRuntime ensures macOS and required tools are available.
func ValidatePruneRuntime() error {
	if runtime.GOOS != "darwin" {
		return fmt.Errorf("this implementation requires macOS")
	}
	info, err := os.Stat(metadataCopyCommand)
	if err != nil || info.IsDir() {
		return fmt.Errorf("%s is not executable", metadataCopyCommand)
	}
	if info.Mode()&0o111 == 0 {
		return fmt.Errorf("%s is not executable", metadataCopyCommand)
	}
	return nil
}

// CopyMetadataTemplate runs /bin/cp -p from source to dest.
func CopyMetadataTemplate(source, dest string) error {
	cmd := exec.Command(metadataCopyCommand, "-p", source, dest)
	if out, err := cmd.CombinedOutput(); err != nil {
		detail := string(out)
		if detail == "" {
			detail = err.Error()
		}
		return fmt.Errorf("could not copy filesystem metadata: %s", detail)
	}
	return nil
}