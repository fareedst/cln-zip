// [IMPL-CLN_ZIP_PROCESS_HOOKS_TS]
export type ProcessEvent = {
  type: string;
  zip?: string;
  entry?: string;
  removed?: number;
  kept?: number;
  changed?: boolean;
  dryRun?: boolean;
  message?: string;
  processed?: number;
  failed?: number;
  skippedUnchanged?: number;
};