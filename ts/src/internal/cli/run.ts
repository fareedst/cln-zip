// [IMPL-CLN_ZIP_CLI_TS]
import { isPruneError } from "../prune/pruner.js";
import { colorEnabled, newReporter } from "../report/reporter.js";
import { newZipTreePruner } from "../prune/pruner.js";
import { writeHelp } from "./help.js";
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