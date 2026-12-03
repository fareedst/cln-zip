package report

// ANSI palette (IMPL-CLN_ZIP_COLOR_GO).
const (
	red   = "\x1b[31m"
	green = "\x1b[32m"
	cyan  = "\x1b[36m"
	bold  = "\x1b[1m"
	reset = "\x1b[0m"
)

func paint(text, code string, enabled bool) string {
	if !enabled {
		return text
	}
	return code + text + reset
}