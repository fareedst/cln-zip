// [REQ-CLN_ZIP_TS_SPINE] [IMPL-CLN_ZIP_CLI_TS]
import { run } from "../../internal/cli/run.js";

const code = await run(process.argv.slice(2));
process.exit(code);