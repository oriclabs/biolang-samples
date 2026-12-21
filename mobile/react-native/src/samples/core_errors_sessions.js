// Ported from javascript/core/errors_sessions.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// BioLang errors as JavaScript exceptions, variables that stay inside one
// session, and functions loaded from a .bl file into a session and called
// with JavaScript values. core/biolang_code shows how to send data to BioLang
// code and get it back.

import { BioLang } from '@biolang/react-native';
import { fixed, repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  // Run a call and say whether it threw a BioLang error (a plain Error).
  function outcome(action) {
    try {
      action();
      return "not caught";
    } catch {
      return "caught";
    }
  }

  // Each BioLang.create() is a separate interpreter with its own variables.
  const a = await BioLang.create();
  const b = await BioLang.create();

  // 1. Errors: an undefined name, a wrong argument type, an index out of range.
  print(`error undefined name: ${outcome(() => a.evalValue("undefined_name + 1"))}`);
  print(`error wrong type: ${outcome(() => a.gcContent(42))}`);
  print(`error index out of range: ${outcome(() => a.evalValue("[1, 2, 3][10]"))}`);

  // 2. Session a keeps threshold and a function that reads it.
  a.setValue("threshold", 30);
  a.evalValue("fn above(xs) { xs |> filter(|x| x > threshold) }");
  const list = (xs) => `[${xs.join(", ")}]`;
  print(`session a above: ${list(a.callValue("above", [[10, 35, 50]]))}`);
  a.setValue("threshold", 40);
  print(`session a above after change: ${list(a.callValue("above", [[10, 35, 50]]))}`);

  // Session b has a namespace of its own.
  let seen;
  try {
    b.evalValue("threshold");
    seen = "yes";
  } catch {
    seen = "no";
  }
  print(`session b sees threshold: ${seen}`);

  // 3. The functions of data/gc_tools.bl, imported into session a and called
  //    with DNA values made in JavaScript.
  a.evalValue(`import "${repo("data/gc_tools.bl")}"`);
  for (const s of ["GCGCGGCCAT", "ATATTAAGCA", "ATGCAGCATC"]) {
    const seq = a.dna(s);
    print(`classify ${s} ${fixed(a.callValue("gc_percent", [seq]), 1)} ${a.callValue("classify", [seq])}`);
  }

  a.dispose();
  b.dispose();
  return `${printed.join('\n')}\n`;
}
