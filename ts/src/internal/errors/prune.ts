// [REQ-CLN_ZIP_PRUNE_ENTRIES]
export class PruneError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "PruneError";
  }
}

export function newPruneError(message: string): PruneError {
  return new PruneError(message);
}

export function newPruneErrorf(format: string, ...args: unknown[]): PruneError {
  let message = format;
  for (const arg of args) {
    message = message.replace("%s", String(arg)).replace("%d", String(arg));
  }
  return new PruneError(message);
}