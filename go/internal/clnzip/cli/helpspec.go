package cli

import (
	_ "embed"
	"fmt"
	"io"
	"strings"

	"gopkg.in/yaml.v3"
)

//go:embed help-spec.yaml
var embeddedHelpSpec []byte

type helpSpecDoc struct {
	Sections []struct {
		Title string `yaml:"title"`
		Body  string `yaml:"body"`
	} `yaml:"sections"`
	Examples []helpExample `yaml:"examples"`
}

type helpExample struct {
	ID       string   `yaml:"id"`
	Category string   `yaml:"category"`
	Summary  string   `yaml:"summary"`
	Argv     []string `yaml:"argv"`
	CI       bool     `yaml:"ci"`
}

func loadHelpSpec() (*helpSpecDoc, error) {
	var doc helpSpecDoc
	if err := yaml.Unmarshal(embeddedHelpSpec, &doc); err != nil {
		return nil, err
	}
	return &doc, nil
}

func ciExampleIDs(doc *helpSpecDoc) []string {
	var ids []string
	for _, ex := range doc.Examples {
		if ex.CI {
			ids = append(ids, ex.ID)
		}
	}
	return ids
}

// WriteShortHelp renders USAGE sections from the embedded help-spec.
func WriteShortHelp(w io.Writer) error {
	doc, err := loadHelpSpec()
	if err != nil {
		return err
	}
	for _, sec := range doc.Sections {
		_, _ = fmt.Fprintf(w, "%s\n%s\n\n", sec.Title, strings.TrimSpace(sec.Body))
	}
	_, _ = fmt.Fprintln(w, "Common options include --dry-run, --jsonl, --no-color, --find, and --list.")
	_, _ = fmt.Fprintln(w, "Run --examples for the full categorized example catalog.")
	return nil
}

// WriteExamples renders the categorized example catalog.
func WriteExamples(w io.Writer) error {
	doc, err := loadHelpSpec()
	if err != nil {
		return err
	}
	lastCat := ""
	for _, ex := range doc.Examples {
		if ex.Category != lastCat {
			if lastCat != "" {
				_, _ = fmt.Fprintln(w)
			}
			_, _ = fmt.Fprintln(w, ex.Category)
			lastCat = ex.Category
		}
		_, _ = fmt.Fprintf(w, "  %s: %s\n", ex.ID, ex.Summary)
		_, _ = fmt.Fprintf(w, "    %s\n", strings.Join(ex.Argv, " "))
	}
	return nil
}