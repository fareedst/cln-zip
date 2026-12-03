// [IMPL-CLN_ZIP_CLI_TS]
export class UsageError extends Error {
  constructor(public readonly msg: string) {
    super(msg);
    this.name = "UsageError";
  }
}

export class MissingArgError extends Error {
  constructor(public readonly option: string) {
    super(`${option}: flag needs an argument`);
    this.name = "MissingArgError";
  }
}

export function fmtInvalidEquals(token: string): string {
  return `invalid option ${token}`;
}