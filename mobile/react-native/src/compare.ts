// The comparison tools/run_samples.py makes, in TypeScript: outputs are
// compared line by line; the text must be the same, and numbers may differ
// within rounding (3, 3.0 and 3.000 are equal; 0.1235 and 0.123457 are equal;
// so are values within one part in a million). Whole numbers must be equal.

// A number standing on its own: not part of a name such as chr1 or rs12.
const NUMBER = /(?<![A-Za-z_\d.])[-+]?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][-+]?\d+)?(?![A-Za-z_\d])/g;

export interface Comparison {
  /** False on any difference beyond rounding. */
  same: boolean;
  /** The largest numeric difference allowed; null when the texts are identical. */
  worst: number | null;
  /** Where that difference is. */
  where?: string;
  /** For a mismatch: the first line that differs, as "line N: want | got". */
  firstDifference?: string;
}

/** Half a unit in the last printed place: 0.1235 -> 0.00005, 3 -> 0.5. */
function halfUnit(token: string): number {
  const [mantissa = '', exponent = '0'] = token.toLowerCase().split('e');
  const decimals = mantissa.split('.')[1]?.length ?? 0;
  return 0.5 * 10 ** (Number(exponent) - decimals);
}

const linesOf = (text: string): string[] =>
  text.replace(/\r\n/g, '\n').replace(/\n+$/, '').split('\n').map((line) => line.trimEnd());

export function compareOutputs(want: string, got: string): Comparison {
  const a = linesOf(want);
  const b = linesOf(got);
  const mismatch = (i: number, before = ''): Comparison => ({
    same: false,
    worst: null,
    firstDifference: `${before}line ${i + 1}: ${a[i] ?? '(none)'} | ${b[i] ?? '(none)'}`,
  });
  if (a.length !== b.length) {
    let i = 0;
    while (i < a.length && i < b.length && a[i] === b[i]) i++;
    return mismatch(i, `${a.length} lines expected, ${b.length} printed; `);
  }
  let identical = true;
  let worst = 0;
  let where = '';
  for (const [i, x] of a.entries()) {
    const y = b[i]!;
    if (x === y) continue;
    identical = false;
    if (x.replace(NUMBER, '#') !== y.replace(NUMBER, '#')) return mismatch(i);
    const ps = x.match(NUMBER) ?? [];
    const qs = y.match(NUMBER) ?? [];
    for (const [k, p] of ps.entries()) {
      const q = qs[k]!;
      const fp = Number(p);
      const fq = Number(q);
      if (fp === fq) continue;
      const places = [p, q].filter((token) => /[.eE]/.test(token)).map(halfUnit);
      if (places.length === 0) return mismatch(i);
      const allowed = Math.max(...places, 1e-6 * Math.max(Math.abs(fp), Math.abs(fq)), 1e-12) * (1 + 1e-9);
      const difference = Math.abs(fp - fq);
      // Written this way round so that a value that is not a number is a mismatch.
      if (!(difference <= allowed)) return mismatch(i);
      if (difference >= worst) {
        worst = difference;
        where = `${p} vs ${q}`;
      }
    }
  }
  return identical
    ? { same: true, worst: null }
    : { same: true, worst, where: where || 'same numbers, written differently' };
}
