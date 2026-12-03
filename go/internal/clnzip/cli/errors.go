package cli

import "fmt"

// UsageError indicates invalid CLI usage (exit 2).
type UsageError struct {
	Msg string
}

func (e *UsageError) Error() string {
	return e.Msg
}

// MissingArgError is a missing plural option argument.
type MissingArgError struct {
	Option string
}

func (e *MissingArgError) Error() string {
	return fmt.Sprintf("%s: flag needs an argument", e.Option)
}

func fmtInvalidEquals(token string) string {
	return fmt.Sprintf("invalid option %s", token)
}