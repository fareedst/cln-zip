// [IMPL-CLN_ZIP_COLOR_TS]
export const red = "\x1b[31m";
export const green = "\x1b[32m";
export const cyan = "\x1b[36m";
export const bold = "\x1b[1m";
export const reset = "\x1b[0m";

export function paint(text: string, code: string, enabled: boolean): string {
  if (!enabled) {
    return text;
  }
  return code + text + reset;
}