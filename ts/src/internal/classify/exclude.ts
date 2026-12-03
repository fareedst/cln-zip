// [IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS] [REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS]
import { minimatch } from "minimatch";

export type ExcludePattern = {
  anchored: boolean;
  components: string[];
};

export function parsePattern(name: string, label: string): ExcludePattern {
  if (
    name === "" ||
    name.includes("\0") ||
    name.includes("\\")
  ) {
    throw new Error(`invalid exclude ${label} pattern: ${JSON.stringify(name)}`);
  }
  let anchored = name.startsWith("/");
  let path = name;
  if (anchored) {
    path = path.slice(1);
  }
  path = path.replaceAll("\\", "/");
  if (path === "") {
    throw new Error(`invalid exclude ${label} pattern: ${JSON.stringify(name)}`);
  }
  const parts = path.split("/");
  for (const c of parts) {
    if (c === "" || c === "." || c === "..") {
      throw new Error(`invalid exclude ${label} pattern: ${JSON.stringify(name)}`);
    }
  }
  return { anchored, components: parts };
}

export function normalizePatterns(
  names: string[],
  label: string,
): ExcludePattern[] {
  return names.map((n) => parsePattern(n, label));
}

function componentMatchGlob(pattern: string, component: string): boolean {
  return minimatch(component, pattern, {
    dot: true,
    noglobstar: true,
    nobrace: true,
  });
}

function componentsMatchGlob(
  entryComponents: string[],
  patternComponents: string[],
): boolean {
  if (entryComponents.length !== patternComponents.length) {
    return false;
  }
  for (let i = 0; i < patternComponents.length; i++) {
    if (!componentMatchGlob(patternComponents[i]!, entryComponents[i]!)) {
      return false;
    }
  }
  return true;
}

function subsequenceMatch(
  components: string[],
  patternComponents: string[],
  anchored: boolean,
): boolean {
  const length = patternComponents.length;
  if (length === 0 || components.length < length) {
    return false;
  }
  const starts: number[] = anchored ? [0] : [];
  if (!anchored) {
    for (let i = 0; i <= components.length - length; i++) {
      starts.push(i);
    }
  }
  for (const start of starts) {
    if (
      componentsMatchGlob(
        components.slice(start, start + length),
        patternComponents,
      )
    ) {
      return true;
    }
  }
  return false;
}

function suffixMatch(
  components: string[],
  patternComponents: string[],
  anchored: boolean,
): boolean {
  const length = patternComponents.length;
  if (length === 0 || components.length < length) {
    return false;
  }
  const start = components.length - length;
  if (anchored && start !== 0) {
    return false;
  }
  return componentsMatchGlob(
    components.slice(start),
    patternComponents,
  );
}

export function normalizedComponents(entryName: string): string[] {
  const n = entryName.replaceAll("\\", "/");
  const parts = n.split("/");
  const out: string[] = [];
  for (const p of parts) {
    if (p !== "") {
      out.push(p);
    }
  }
  return out;
}

export function directoryEntry(entryName: string): boolean {
  return entryName.replaceAll("\\", "/").endsWith("/");
}

export { subsequenceMatch, suffixMatch };