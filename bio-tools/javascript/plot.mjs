// A histogram of read lengths, saved as an SVG picture.
import { writeFileSync } from "node:fs";
import { BioLang } from "biolang";

const bl = await BioLang.create();
const lengths = [92, 95, 97, 98, 99, 100, 100, 101, 101, 102, 103, 103, 104, 106, 109];
const picture = bl.histogram(lengths, { bins: 6, title: "Read lengths", xlabel: "Length (bases)", ylabel: "Reads" });
writeFileSync("histogram.svg", String(picture));
console.log("Saved histogram.svg");
