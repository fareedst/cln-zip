// [IMPL-CLN_ZIP_CLI_TS]
import { isPruneError } from "../prune/pruner.js";
import { colorEnabled, newReporter } from "../report/reporter.js";
import { newZipTreePruner } from "../prune/pruner.js";
import { writeExamplesHelp, writeHelp } from "./help.js";
import { parseArgv as parseSelectionArgv } from "../selection/options.js";
import { runInspect, usesSelectionPipeline } from "../selection/pipeline.js";
import { MissingArgError, UsageError } from "./errors.js";
import { parseArgv } from "./parse.js";

export async function run(argv: string[]): Promise<number> {
  let cfg;
  try {
    cfg = parseArgv(argv, null, process.stdout, process.stderr);
  } catch (err) {
    if (err instanceof MissingArgError || err instanceof UsageError) {
      process.stderr.write(`${(err as Error).message}\n`);
      writeHelp(process.stderr, false, false);
      return 2;
    }
    process.stderr.write(`${(err as Error).message}\n`);
    return 2;
  }
  if (cfg.examples) {
    writeExamplesHelp(cfg.stdout);
    return 0;
  }
  if (cfg.help) {
    writeHelp(cfg.stdout, cfg.jsonl, cfg.noColor);
    return 0;
  }

  const color = colorEnabled(cfg.stdout, cfg.noColor) && !cfg.jsonl;
  const rep = newReporter(
    cfg.stdout,
    cfg.stderr,
    cfg.jsonl,
    color,
    cfg.dryRun,
  );

  if (usesSelectionPipeline(cfg)) {
    const selArgv = buildSelectionArgv(cfg);
    const opts = parseSelectionArgv(selArgv);
    return await runInspect(cfg.zipPaths, opts, cfg.gitignore, rep);
  }

  let pruner;
  try {
    pruner = await newZipTreePruner({
      excludeDirs: cfg.excludeDirs,
      excludeFiles: cfg.excludeFiles,
      gitignore: cfg.gitignore,
      stdout: cfg.stdout,
      stderr: cfg.stderr,
      reporter: rep,
      showUnchanged: cfg.showUnchanged,
      dryRun: cfg.dryRun,
    });
  } catch (err) {
    process.stderr.write(`${(err as Error).message}\n`);
    return 2;
  }

  try {
    await pruner.pruneFiles(cfg.zipPaths);
  } catch (err) {
    if (isPruneError(err) && cfg.jsonl) {
      return 1;
    }
    if (isPruneError(err)) {
      process.stderr.write(`FAILED: ${err.message}\n`);
    }
    return 1;
  }
  return 0;
}

function buildSelectionArgv(cfg: Awaited<ReturnType<typeof parseArgv>>): string[] {
  const argv: string[] = [];
  if (cfg.list) argv.push("--list");
  if (cfg.find) argv.push("--find");
  if (cfg.dryRun) argv.push("--dry-run");
  if (cfg.explain) argv.push("--explain");
  if (cfg.invertMatch) argv.push("--invert-match");
  for (const d of cfg.excludeDirs) {
    argv.push("--exclude-dir", d);
  }
  for (const f of cfg.excludeFiles) {
    argv.push("--exclude-file", f);
  }
  for (const p of cfg.excludePaths) {
    argv.push("--exclude-path", p);
  }
  for (const p of cfg.keepPaths) {
    argv.push("--keep-path", p);
  }
  return argv;
}