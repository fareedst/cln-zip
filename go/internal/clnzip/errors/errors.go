// Package errors defines cln-zip domain errors.
package errors

import "fmt"

// PruneError indicates one or more archives failed during pruning.
type PruneError struct {
	Msg string
}

func (e *PruneError) Error() string {
	return e.Msg
}

// NewPruneError builds a PruneError.
func NewPruneError(format string, args ...any) *PruneError {
	return &PruneError{Msg: fmt.Sprintf(format, args...)}
}

// SafetyError indicates a ZIP cannot be rewritten safely.
type SafetyError struct {
	Msg string
}

func (e *SafetyError) Error() string {
	return e.Msg
}

// NewSafetyError builds a SafetyError with a formatted message.
func NewSafetyError(format string, args ...any) *SafetyError {
	return &SafetyError{Msg: fmt.Sprintf(format, args...)}
}