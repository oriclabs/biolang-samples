// Runs the bundled samples and the device check; the screen and the auto-run
// both use this.

import { Platform } from 'react-native';
import {
  BioLang,
  BioLangError,
  type BioTableValue,
  INTERFACE_VERSION,
  table,
  version,
} from '@biolang/react-native';

import assets from '../assets/samples.json';
import { compareOutputs } from './compare';
import { pictureSample, samplePictures, sampleRunners, tour } from './sampleList.g';
import { setSampleRoot } from './support';

/** One bundled sample, from assets/samples.json. */
export interface SampleInfo {
  name: string;
  title: string;
  /**
   * The catalogue's note when BioLang is known not to reproduce the expected
   * output (the same on every platform), else null.
   */
  known_failure: string | null;
  not_applicable: string | null;
}

export type Status = 'pass' | 'pass within rounding' | 'known mismatch' | 'mismatch' | 'error' | 'n/a';

export interface SampleResult {
  info: SampleInfo;
  status: Status;
  output: string;
  expected: string;
  ms: number;
  note: string | null;
}

/** What the app's native code passes to the JavaScript side (MainActivity.kt, SceneDelegate.swift). */
export interface LaunchProps {
  /** The app's cache folder: a real path, which BioLang opens files by. */
  cacheDir: string;
  /** Where the auto-run's files go: a folder that adb or simctl can read. */
  resultsDir: string;
  /** The ABI the app runs as, such as x86_64. */
  abi: string;
  /** True when the app was started to run everything by itself, as CI does. */
  autorun?: boolean;
}

const files: Record<string, string> = assets.files;
const expected: Record<string, string> = assets.expected;
export const samples: SampleInfo[] = assets.samples;

/** Lets the screen draw before the JavaScript thread is busy again. */
const breathe = () => new Promise<void>((resolve) => setTimeout(resolve, 20));

/**
 * Writes the samples' inputs to the app's cache folder, with BioLang's own
 * write_text, and gives the folder they are in.
 */
export async function prepare(cacheDir: string): Promise<string> {
  const root = `${cacheDir}/biolang_samples`;
  const bl = await BioLang.create();
  try {
    bl.mkdir(`${root}/data`);
    // Where the scripts that stand alone save their files.
    bl.mkdir(`${root}/out`);
    for (const [name, text] of Object.entries(files)) bl.writeText(`${root}/${name}`, text);
  } finally {
    bl.dispose();
  }
  setSampleRoot(root);
  return root;
}

/** Runs one sample, times it, and compares its output with the expected one. */
export async function runSample(info: SampleInfo): Promise<SampleResult> {
  const want = expected[info.name] ?? '';
  const result = (status: Status, output: string, ms: number, note: string | null): SampleResult => ({
    info, status, output, expected: want, ms, note,
  });
  if (info.not_applicable) return result('n/a', '', 0, info.not_applicable);
  const run = sampleRunners[info.name];
  if (!run) return result('error', '', 0, 'not ported');
  await breathe();
  const started = performance.now();
  let output: string;
  try {
    output = await run();
  } catch (e) {
    const ms = performance.now() - started;
    return result('error', '', ms, e instanceof Error ? `${e.message}\n${e.stack ?? ''}` : String(e));
  }
  const ms = performance.now() - started;
  const c = compareOutputs(want, output);
  if (c.same) {
    let note = c.worst === null ? null : c.worst === 0 ? c.where! : `largest difference ${c.worst.toPrecision(3)} (${c.where})`;
    if (info.known_failure) note = 'matches, though the catalogue lists it as failing';
    return result(c.worst === null ? 'pass' : 'pass within rounding', output, ms, note);
  }
  if (info.known_failure) {
    return result('known mismatch', output, ms, `${info.known_failure}\n\nFirst difference: ${c.firstDifference}`);
  }
  return result('mismatch', output, ms, c.firstDifference!);
}

/** The device check: what the engine is, and how fast values cross. */
export interface DeviceCheck {
  lines: [label: string, value: string][];
  ok: boolean;
}

const ms = (time: number) => `${time.toFixed(1)} ms`;

export async function deviceCheck(abi: string): Promise<DeviceCheck> {
  const { major, minor, patch } = Platform.constants.reactNativeVersion;
  const hermes = (globalThis as { HermesInternal?: unknown }).HermesInternal != null;
  const lines: DeviceCheck['lines'] = [
    ['engine', version()],
    ['C interface', String(INTERFACE_VERSION)],
    ['ABI', abi],
    ['OS', `${Platform.OS} ${Platform.Version}`],
    ['React Native', `${major}.${minor}.${patch}${hermes ? ', Hermes' : ''}${__DEV__ ? ', debug' : ''}`],
  ];
  let ok = true;
  const bl = await BioLang.create({ onOutput: () => {} });
  try {
    // Total, then the part spent sending the value (set) and getting it back (get).
    const roundTrip = (label: string, name: string, value: unknown, right: (back: any) => boolean) => {
      const started = performance.now();
      bl.setValue(name, value);
      const sent = performance.now();
      const back = bl.getValue(name);
      const done = performance.now();
      const good = right(back);
      ok &&= good;
      lines.push([label, `${ms(done - started)} (set ${ms(sent - started)}, get ${ms(done - sent)})${good ? '' : ' (WRONG VALUES)'}`]);
    };
    await breathe();
    const xs = Array.from({ length: 1_000_000 }, (_, i) => i * 0.5);
    roundTrip('1M-element list round trip', 'xs', xs, (back: number[]) =>
      back.length === xs.length && back[999_999] === xs[999_999] && bl.evalValue('sum(xs)') === 249_999_750_000);
    await breathe();
    const rows = Array.from({ length: 100_000 }, (_, i) => [`g${i}`, i, i * 0.25, i % 2 === 0]);
    roundTrip('100k-row table round trip', 't', table(['gene', 'n', 'score', 'even'], rows), (back: BioTableValue) =>
      back.length === 100_000 && back.rows[99_999]![0] === 'g99999' && bl.evalValue('nrow(t)') === 100_000);

    // A run that never ends, stopped from the JavaScript thread.
    const running = bl.evalValueAsync('let n = 0\nwhile true { n = n + 1 }').then(
      () => 'nothing',
      (e) => (e instanceof BioLangError ? e.kind : String(e)),
    );
    await new Promise<void>((resolve) => setTimeout(resolve, 300));
    const asked = performance.now();
    bl.interrupt();
    const kind = await running;
    const stopped = ms(performance.now() - asked);
    const usable = (await bl.evalValueAsync('1 + 1')) === 2;
    ok = ok && kind === 'Interrupted' && usable;
    lines.push(['interrupt a running eval', kind === 'Interrupted'
      ? `stopped in ${stopped} (Interrupted); session ${usable ? 'still usable' : 'NOT usable'}`
      : `stopped with ${kind}`]);
  } finally {
    bl.dispose();
  }
  return { lines, ok };
}

/**
 * Writes a line for CI to read. A release build still logs console.warn:
 * logcat tag ReactNativeJS on Android, the unified log on iOS. The lines also
 * go to results.txt in the sample folder (see writeResults).
 */
const logged: string[] = [];
export function log(line: string): void {
  logged.push(line);
  console.warn(line);
}

export { tour };

/** A picture a sample drew: its file name and the SVG. */
export type Picture = { name: string; svg: string };

/** Whether a sample draws pictures, which the screen shows beside its output. */
export const draws = (name: string): boolean => name in samplePictures;

/**
 * The SVGs a drawing sample saved in its last run, read with BioLang's
 * read_text; none before it ran.
 */
export async function readPictures(root: string, sample: string): Promise<Picture[]> {
  const bl = await BioLang.create();
  try {
    return (samplePictures[sample] ?? [])
      .map((file) => `${root}/${file}`)
      .filter((path) => bl.fileExists(path) === true)
      .map((path) => ({ name: path.split('/').pop()!, svg: String(bl.readText(path)) }));
  } finally {
    bl.dispose();
  }
}

/**
 * Says which screen is up, for pictures of an auto-run: logs it and writes it
 * to screen.txt in `folder`, which .github/scripts/screens.sh reads.
 */
export async function showing(folder: string, name: string): Promise<void> {
  log(`RESULT screen ${name}`);
  const bl = await BioLang.create();
  try {
    bl.mkdir(folder);
    bl.writeText(`${folder}/screen.txt`, name);
    // Kept until screens.sh writes taken.txt: a picture can take over ten
    // seconds on the iOS simulator. Should it never come, go on.
    const taken = `${folder}/taken.txt`;
    for (const until = Date.now() + 90000; Date.now() < until; ) {
      if (bl.fileExists(taken) === true && String(bl.readText(taken)).trim() === name) break;
      await new Promise<void>((resolve) => setTimeout(resolve, 500));
    }
  } finally {
    bl.dispose();
  }
}

/** The result left on the screen at the end of an auto-run, for a picture of it. */
export const picture = (results: SampleResult[]) => results.find((r) => r.info.name === pictureSample) ?? null;

/**
 * Saves in `folder` the outputs of all samples as biolang-results.json, for
 * mobile/tools/check_results.py to judge, then the lines logged so far as
 * results.txt, which says that the run is over.
 */
export async function writeResults(folder: string, results: SampleResult[], check: DeviceCheck): Promise<void> {
  const bl = await BioLang.create();
  try {
    bl.mkdir(folder);
    bl.writeText(`${folder}/biolang-results.json`, JSON.stringify({
      date: new Date().toISOString(),
      engine: version(),
      device_check: check,
      samples: results.map((r) => ({
        name: r.info.name, ms: r.ms, output: r.output, error: r.status === 'error' ? r.note ?? '' : null,
      })),
    }));
    bl.writeText(`${folder}/results.txt`, `${logged.join('\n')}\n`);
  } finally {
    bl.dispose();
  }
}

/** A result as one log line. */
export function resultLine(r: SampleResult): string {
  const line = `RESULT ${r.info.name.padEnd(30)} ${r.status.padEnd(21)} ${r.ms.toFixed(1).padStart(9)} ms`;
  return r.status === 'mismatch' || r.status === 'error' || r.status === 'known mismatch'
    ? `${line} | ${(r.note ?? '').replace(/\n/g, ' ').slice(0, 1500)}`
    : line;
}

/**
 * The one line CI looks for: PASS when no sample mismatched or failed (a
 * known mismatch, which the catalogue lists as a BioLang bug, is allowed)
 * and the device check is good; else FAIL and the names.
 */
export function verdict(results: SampleResult[], check: DeviceCheck): string {
  const ran = results.filter((r) => r.status !== 'n/a');
  const bad = ran.filter((r) => r.status === 'mismatch' || r.status === 'error').map((r) => r.info.name);
  if (!check.ok) bad.push('device check');
  return bad.length === 0 && ran.length > 0
    ? `BIOLANG_SAMPLES PASS ${ran.length}/${ran.length}`
    : `BIOLANG_SAMPLES FAIL ${bad.join(' ') || 'no samples'}`;
}
