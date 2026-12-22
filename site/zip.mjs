// Makes a zip file: zip([{ name, bytes }]) gives its bytes. The same files
// always give the same zip.
import { crc32, deflateRawSync } from "node:zlib";

const DATE = 0x5821; // 1 January 2024, for every file

export function zip(entries) {
  const parts = [], directory = [];
  let at = 0;
  for (const { name, bytes } of entries) {
    const path = Buffer.from(name, "utf8"), packed = deflateRawSync(bytes, { level: 9 });
    // What the local header and the directory's entry share.
    const facts = Buffer.alloc(26);
    facts.writeUInt16LE(20, 0);
    facts.writeUInt16LE(0x0800, 2); // names are UTF-8
    facts.writeUInt16LE(8, 4);
    facts.writeUInt16LE(DATE, 8);
    facts.writeUInt32LE(crc32(bytes), 10);
    facts.writeUInt32LE(packed.length, 14);
    facts.writeUInt32LE(bytes.length, 18);
    facts.writeUInt16LE(path.length, 22);
    const local = Buffer.concat([Buffer.from("PK\x03\x04", "latin1"), facts, path, packed]);
    const rest = Buffer.alloc(14);
    // Scripts stay runnable.
    rest.writeUInt32LE(((/\.sh$|(^|\/)gradlew$/.test(name) ? 0o100755 : 0o100644) << 16) >>> 0, 6);
    rest.writeUInt32LE(at, 10);
    directory.push(Buffer.concat([Buffer.from("PK\x01\x02\x14\x03", "latin1"), facts, rest, path]));
    parts.push(local);
    at += local.length;
  }
  const list = Buffer.concat(directory), end = Buffer.alloc(22);
  end.write("PK\x05\x06", 0, "latin1");
  end.writeUInt16LE(entries.length, 8);
  end.writeUInt16LE(entries.length, 10);
  end.writeUInt32LE(list.length, 12);
  end.writeUInt32LE(at, 16);
  return Buffer.concat([...parts, list, end]);
}
