package report

import "strings"

// PaintBold wraps text in bold ANSI when enabled caller applies TTY gating first.
func PaintBold(text string) string {
	return bold + text + reset
}

// PaintCyan wraps a flag token in cyan.
func PaintCyan(text string) string {
	return cyan + text + reset
}

// HelpPaintFlags adds cyan to tokens that look like flags in a line.
func HelpPaintFlags(line string) string {
	var b strings.Builder
	fields := strings.Fields(line)
	for i, f := range fields {
		if i > 0 {
			b.WriteByte(' ')
		}
		if strings.HasPrefix(f, "--") || (len(f) > 1 && f[0] == '-' && f[1] != '-') {
			b.WriteString(PaintCyan(f))
		} else {
			b.WriteString(f)
		}
	}
	return b.String()
}