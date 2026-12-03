// Package main is the cln-zip Go CLI entry.
package main

import (
	"os"

	"github.com/fareedst/cln-zip/go/internal/clnzip/cli"
)

func main() {
	os.Exit(cli.Run(os.Args[1:]))
}