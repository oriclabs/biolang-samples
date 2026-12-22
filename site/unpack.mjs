// node site/unpack.mjs <project> <folder>: makes a project's download and
// unpacks it, as a reader would, to run it with nothing else around it.
import { chmodSync, mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { inflateRawSync } from "node:zlib";
import { build } from "./build.mjs";

/** The files in a zip made by zip.mjs: a map from name to content. */
export function unpack(zip) {
  const files = new Map();
  for (let at = 0; zip.readUInt32LE(at) === 0x04034b50;) {
    const packed = zip.readUInt32LE(at + 18), length = zip.readUInt16LE(at + 26), start = at + 30 + length;
    files.set(zip.toString("utf8", at + 30, start), inflateRawSync(zip.subarray(start, start + packed)));
    at = start + packed;
  }
  return files;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === join(process.argv[1])) {
  const [project, folder] = process.argv.slice(2), zip = build().get(`downloads/${project}.zip`);
  if (!zip || !folder) throw new Error("usage: node site/unpack.mjs <project> <folder>");
  for (const [name, bytes] of unpack(zip)) {
    const path = join(folder, name);
    mkdirSync(dirname(path), { recursive: true });
    writeFileSync(path, bytes);
    if (name.endsWith(".sh")) chmodSync(path, 0o755);
  }
}
