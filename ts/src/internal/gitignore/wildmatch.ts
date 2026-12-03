// [IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS] [ARCH-CLN_ZIP_GITIGNORE_ENGINE_TS]
import { minimatch } from "minimatch";

export function matchPattern(
  pattern: string,
  path: string,
  directoryOnly: boolean,
  anchored: boolean,
  hasSlash: boolean,
): boolean {
  if (path === "") {
    return false;
  }
  path = path.replaceAll("\\", "/");
  let matchPattern = pattern;
  let matchAnchored = anchored;
  if (!hasSlash && !matchAnchored) {
    matchPattern = `**/${matchPattern}`;
  } else if (hasSlash) {
    matchAnchored = true;
  }
  const matched = matchGlob(matchPattern, path, matchAnchored);
  if (!matched) {
    return false;
  }
  if (!directoryOnly) {
    return true;
  }
  return directoryOnly;
}

function matchGlob(pattern: string, path: string, anchored: boolean): boolean {
  if (pattern.includes("**")) {
    const re = compileDoubleStarPattern(pattern, anchored);
    return re.test(path);
  }
  if (anchored) {
    return minimatch(path, pattern, { dot: true, nobrace: true });
  }
  const parts = path.split("/");
  for (let i = 0; i < parts.length; i++) {
    const suffix = parts.slice(i).join("/");
    if (minimatch(suffix, pattern, { dot: true, nobrace: true })) {
      return true;
    }
  }
  return false;
}

function compileDoubleStarPattern(pattern: string, _anchored: boolean): RegExp {
  let source = "\\A";
  let index = 0;
  while (index < pattern.length) {
    const char = pattern[index]!;
    if (char === "\\" && index + 1 < pattern.length) {
      source += escapeRegex(pattern[index + 1]!);
      index += 2;
      continue;
    }
    if (index + 3 <= pattern.length && pattern.slice(index, index + 3) === "**/") {
      source += "(?:.*/)*";
      index += 3;
      continue;
    }
    if (index + 2 <= pattern.length && pattern.slice(index, index + 2) === "**") {
      source += ".*";
      index += 2;
      if (index < pattern.length && pattern[index] === "/") {
        source += "/";
        index++;
      }
      continue;
    }
    switch (char) {
      case "*":
        source += "[^/]*";
        break;
      case "?":
        source += "[^/]";
        break;
      default:
        source += escapeRegex(char);
    }
    index++;
  }
  source += "\\z";
  return new RegExp(source.replace("\\A", "^").replace("\\z", "$"));
}

function escapeRegex(char: string): string {
  return char.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}