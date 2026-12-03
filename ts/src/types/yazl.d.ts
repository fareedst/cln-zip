declare module "yazl" {
  import type { Readable } from "node:stream";

  export type AddBufferOptions = {
    compress?: boolean;
    mtime?: Date;
    mode?: number;
    crc32?: number;
  };

  export class ZipFile {
    addBuffer(
      buffer: Buffer,
      metadataPath: string,
      options?: AddBufferOptions,
    ): void;
    end(options?: { forceZip64Format?: boolean }): void;
    readonly outputStream: Readable;
  }
}