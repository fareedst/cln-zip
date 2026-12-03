package report

// Silent is a Reporter that discards all output (embedder hooks only).
func Silent() *Reporter {
	return NewReporter(discard{}, discard{}, false, false, false)
}

type discard struct{}

func (discard) Write(p []byte) (int, error) { return len(p), nil }