package prune

// ProcessEvent is delivered to embedder hooks ([IMPL-CLN_ZIP_PROCESS_HOOKS_GO]).
type ProcessEvent struct {
	Type             string
	Zip              string
	Entry            string
	Removed          int
	Kept             int
	Changed          bool
	DryRun           bool
	Message          string
	Processed        int
	Failed           int
	SkippedUnchanged int
}