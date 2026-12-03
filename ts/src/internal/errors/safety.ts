// [REQ-CLN_ZIP_REJECT_UNSAFE_INPUT]
export class SafetyError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "SafetyError";
  }
}

export function newSafetyError(message: string): SafetyError {
  return new SafetyError(message);
}