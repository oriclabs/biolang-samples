// The two number formats the expected output uses, matching C's printf.

/** fixed(0.56410, 4) is "0.5641". */
export const fixed = (x, decimals) => Number(x).toFixed(decimals);

/** A p-value as the samples print it: sci(1.2345e-5) is "1.235e-05". */
export function sci(x) {
  const [mantissa, exponent] = Number(x).toExponential(3).split("e");
  const sign = exponent.startsWith("-") ? "-" : "+";
  const digits = exponent.replace(/^[+-]/, "").padStart(2, "0");
  return `${mantissa}e${sign}${digits}`;
}
