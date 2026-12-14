// Provenance and checkpoints, which only BioLang has: withProvenance wraps a
// value with a record of where it came from, provenance reads that record
// back, provenanceChain follows the parent links, and checkpoint /
// resumeCheckpoint save a value under a name and fetch it again.
// A wrapped value is a plain object {__value, __provenance} in JavaScript,
// so it can be passed back as another step's parent.
//
// Only deterministic things are printed: with_provenance stamps each record
// with the current time, so the sample checks the timestamp's form, not its
// value. checkpoint writes ~/.biolang/checkpoints/<name>.json.

import { BioLang } from "biolang";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root(), write: true });
const show = (v) => (v === null ? "nil" : Array.isArray(v) ? `[${v.map(show).join(", ")}]` : String(v));
const sortedKeys = (record) => Object.keys(record).sort();
const operations = (chain) => chain.map((p) => p.operation);

const counts = [12, 7, 30, 5, 18];

// Three steps, each wrapping its result and pointing at the step before.
const loaded = bl.withProvenance(counts, { operation: "load", source: "inline list" });
const kept = bl.withProvenance(loaded.__value.filter((x) => x >= 10), { operation: "filter", rule: "x >= 10", parent: loaded });
const total = bl.withProvenance(bl.sum(kept.__value), { operation: "sum", parent: kept });

console.log(`wrapped keys ${show(sortedKeys(total))}`);
console.log(`values load ${show(loaded.__value)} filter ${show(kept.__value)} sum ${total.__value}`);

const meta = bl.provenance(total);
const metaKeys = sortedKeys(meta).filter((k) => k !== "parent");
console.log(`provenance keys ${show(metaKeys)} operation ${meta.operation}`);
const rfc3339 = "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$";
console.log(`provenance timestamp is RFC 3339 ${bl.regexMatch(meta.timestamp, rfc3339)}`);
console.log(`provenance filter rule ${bl.provenance(kept).rule} source ${bl.provenance(loaded).source}`);

// The chain runs from the last step back to the first.
const chain = bl.provenanceChain(total);
console.log(`chain length ${chain.length} operations ${show(operations(chain))}`);
console.log(`chain from filter ${show(operations(bl.provenanceChain(kept)))}`);

// A string as the metadata is taken as the operation's name.
const scaled = bl.provenance(bl.withProvenance(2.5, "scale"));
console.log(`string meta keys ${show(sortedKeys(scaled))} operation ${scaled.operation}`);

// Values without provenance: nil comes back as null.
console.log(`provenance of a plain list ${show(bl.provenance(counts))} of a string ${show(bl.provenance("text"))}`);
console.log(`chain of a plain list ${show(bl.provenanceChain(counts))}`);

// Checkpoints: checkpoint returns its value unchanged; resumeCheckpoint gives
// back what was saved under the name, and null for a name never saved. Records
// are compared by their printed text.
const summary = { genes: ["TP53", "BRCA1"], kept: kept.__value.length, total: total.__value };
const saved = bl.checkpoint("biolang_samples_core_provenance", summary);
console.log(`checkpoint returns its value ${bl.str(saved) === bl.str(summary)}`);
const resumed = bl.resumeCheckpoint("biolang_samples_core_provenance");
console.log(`resume_checkpoint text ${bl.str(resumed)}`);
console.log(`resume_checkpoint same text as saved ${bl.str(resumed) === bl.str(summary)}`);
console.log(`resume_checkpoint never saved ${show(bl.resumeCheckpoint("biolang_samples_core_provenance_never_saved"))}`);
