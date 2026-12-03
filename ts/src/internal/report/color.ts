// [IMPL-CLN_ZIP_COLOR_TS]
import { bold, cyan, reset } from "./palette.js";

export function paintBold(text: string): string {
  return bold + text + reset;
}

export function paintCyan(text: string): string {
  return cyan + text + reset;
}

export function helpPaintFlags(line: string): string {
  const fields = line.trim().split(/\s+/);
  const parts: string[] = [];
  for (let i = 0; i < fields.length; i++) {
    const f = fields[i]!;
    if (
      f.startsWith("--") ||
      (f.length > 1 && f[0] === "-" && f[1] !== "-")
    ) {
      parts.push(paintCyan(f));
    } else {
      parts.push(f);
    }
  }
  return parts.join(" ");
}