// The BioLang samples on a phone: "Run all" runs each bundled sample (the
// desktop JavaScript sample, ported to return its output) and compares the
// output with expected/<area>/<sample>.txt the way tools/run_samples.py does.
// Tap a sample for its output and the expected output. "Check device" reports
// the engine, the ABI, how long large values take to cross, and whether a
// running eval can be interrupted.
//
// A sample that draws also shows the pictures it drew, with react-native-svg.
//
// Started with the auto-run argument (see the README), the app does both by
// itself and logs BIOLANG_SAMPLES PASS n/n, or FAIL and the names, then shows
// the list, one sample of each area (`tour`) and one result in turn, for
// pictures of each screen.

import React, { useCallback, useEffect, useRef, useState } from 'react';
import { BackHandler, Platform, Pressable, ScrollView, StatusBar, StyleSheet, Text, View, useWindowDimensions } from 'react-native';
import { SvgXml } from 'react-native-svg';

import {
  type DeviceCheck,
  type LaunchProps,
  type SampleInfo,
  type SampleResult,
  deviceCheck,
  log,
  type Picture,
  draws,
  picture,
  prepare,
  readPictures,
  resultLine,
  runSample,
  samples,
  showing,
  tour,
  verdict,
  writeResults,
} from './src/runner';

type Results = Record<string, SampleResult>;

const COLOURS: Record<string, string> = {
  pass: '#1a7f37',
  'pass within rounding': '#1a7f37',
  'known mismatch': '#9a6700',
  mismatch: '#cf222e',
  error: '#cf222e',
};

function summarise(results: SampleResult[], totalMs: number | null): string {
  const counts = new Map<string, number>();
  for (const r of results) counts.set(r.status, (counts.get(r.status) ?? 0) + 1);
  const parts = [...counts].map(([status, n]) => `${n} ${status}`).join(', ');
  const total = totalMs === null ? '' : ` in ${(totalMs / 1000).toFixed(1)} s`;
  return `${results.length} of ${samples.length} run${total}: ${parts}`;
}

export default function App({ cacheDir, resultsDir, abi, autorun }: LaunchProps) {
  const [root, setRoot] = useState<string | null>(null);
  const [failed, setFailed] = useState<string | null>(null);
  const [results, setResults] = useState<Results>({});
  const [running, setRunning] = useState<string | null>(null);
  const [totalMs, setTotalMs] = useState<number | null>(null);
  const [check, setCheck] = useState<DeviceCheck | null>(null);
  const [shown, setShown] = useState<SampleResult | null>(null);
  const [pictures, setPictures] = useState<Record<string, Picture[]>>({});
  const [tab, setTab] = useState<Tab>('output');
  // The sample folder, also for calls made before the state has it.
  const folder = useRef<string | null>(null);

  const runOne = useCallback(async (info: SampleInfo) => {
    setRunning(info.name);
    const result = await runSample(info);
    if (draws(info.name) && folder.current !== null) {
      const drawn = await readPictures(folder.current, info.name);
      setPictures((before) => ({ ...before, [info.name]: drawn }));
    }
    setResults((before) => ({ ...before, [info.name]: result }));
    setRunning(null);
    return result;
  }, []);

  const runAll = useCallback(async () => {
    setResults({});
    setTotalMs(null);
    const started = performance.now();
    const done: SampleResult[] = [];
    for (const info of samples) done.push(await runOne(info));
    const total = performance.now() - started;
    setTotalMs(total);
    return { done, total };
  }, [runOne]);

  const checkDevice = useCallback(async () => {
    setRunning('device check');
    try {
      const result = await deviceCheck(abi);
      setCheck(result);
      return result;
    } catch (e) {
      const result: DeviceCheck = { lines: [['failed', String(e)]], ok: false };
      setCheck(result);
      return result;
    } finally {
      setRunning(null);
    }
  }, [abi]);

  // Called when the detail screen has been laid out (see the auto-run).
  const drawn = useRef<(() => void) | null>(null);
  const onDrawn = useCallback(() => drawn.current?.(), []);

  const started = useRef(false);
  useEffect(() => {
    if (started.current) return;
    started.current = true;
    (async () => {
      folder.current = await prepare(cacheDir);
      setRoot(folder.current);
      if (!autorun) return;
      const device = await checkDevice();
      for (const [label, value] of device.lines) log(`RESULT ${label}: ${value}`);
      const { done, total } = await runAll();
      for (const r of done) log(resultLine(r));
      log(`RESULT summary: ${summarise(done, total)}`);
      log(verdict(done, device));
      // The list, one sample of each area and one result, each kept until
      // screens.sh has its picture (`showing`); the result stays on the
      // screen, for the run's own picture.
      const show = (result: SampleResult | null, tab: Tab = 'output') =>
        new Promise<void>((resolve) => {
          drawn.current = () => setTimeout(resolve, 500);
          setTab(tab);
          setShown(result);
          // The list has no "drawn" signal; and should one not come, go on.
          // On the iOS simulator the screen after the steroid study's plots
          // (15,000 points) can take over a minute to come up, so a sample
          // waits for its own "drawn" that long rather than three seconds.
          setTimeout(resolve, result === null ? 1000 : 120000);
        });
      await show(null);
      await showing(resultsDir, 'samples');
      for (const [screen, name] of tour) {
        const result = done.find((r) => r.info.name === name) ?? null;
        if (result === null) continue;
        await show(result, draws(name) ? 'pictures' : 'output');
        await showing(resultsDir, screen);
      }
      const last = picture(done);
      if (last !== null) {
        await show(last);
        log(`RESULT shown ${last.info.name}`);
        await showing(resultsDir, 'result');
      }
      await writeResults(resultsDir, done, device);
      log('RESULT saved');
    })().catch((e) => {
      setFailed(String(e));
      log(`BIOLANG_SAMPLES FAIL the app: ${String(e)}`);
    });
  }, [autorun, cacheDir, resultsDir, checkDevice, runAll]);

  useEffect(() => {
    const back = BackHandler.addEventListener('hardwareBackPress', () => {
      if (shown === null) return false;
      setShown(null);
      return true;
    });
    return () => back.remove();
  }, [shown]);

  if (shown !== null) {
    return (
      <Detail
        key={`${shown.info.name} ${tab}`}
        result={shown}
        pictures={draws(shown.info.name) ? pictures[shown.info.name] ?? [] : null}
        tab={tab}
        setTab={setTab}
        close={() => setShown(null)}
        drawn={onDrawn}
      />
    );
  }

  const done = Object.values(results);
  const idle = root !== null && running === null;
  return (
    <View style={styles.screen}>
      <StatusBar barStyle="dark-content" />
      <ScrollView contentContainerStyle={styles.page}>
        <Text style={styles.title}>BioLang samples</Text>
        {failed !== null && <Text style={{ color: COLOURS.error }}>{failed}</Text>}

        <View style={styles.row}>
          <Text style={styles.heading}>Device check</Text>
          <Button label={running === 'device check' ? 'Checking...' : 'Check device'} id="check" enabled={idle} press={checkDevice} />
        </View>
        {check?.lines.map(([label, value]) => (
          <Text key={label} style={styles.small}>{label}: {value}</Text>
        ))}

        <View style={[styles.row, styles.rule]}>
          <Button label="Run all" id="runAll" enabled={idle} press={runAll} />
          <Text testID="summary" style={styles.summary}>
            {done.length === 0 ? `${samples.length} samples` : summarise(done, totalMs)}
          </Text>
        </View>

        {samples.map((info) => {
          const r = results[info.name];
          return (
            <Pressable
              key={info.name}
              testID={`sample:${info.name}`}
              accessibilityRole="button"
              style={styles.sample}
              onPress={() => {
                if (r) {
                  setTab('output');
                  setShown(r);
                } else if (idle) runOne(info);
              }}>
              <Text style={styles.name}>{info.name}</Text>
              <Text style={[styles.small, { color: COLOURS[r?.status ?? ''] ?? '#57606a' }]}>
                {running === info.name ? 'running...' : r ? `${r.status} · ${r.ms.toFixed(0)} ms` : 'not run'}
              </Text>
              <Text style={styles.small} numberOfLines={2}>{r?.note ?? info.title}</Text>
            </Pressable>
          );
        })}
      </ScrollView>
    </View>
  );
}

type Tab = 'output' | 'expected' | 'pictures';

/**
 * One sample's result: its status and time, then its output, the expected
 * output or, for the plots sample, the pictures it drew.
 */
function Detail({ result, pictures, tab, setTab, close, drawn }: {
  result: SampleResult;
  pictures: Picture[] | null;
  tab: Tab;
  setTab: (tab: Tab) => void;
  close: () => void;
  drawn: () => void;
}) {
  const { width } = useWindowDimensions();
  return (
    <View style={styles.screen}>
      <StatusBar barStyle="dark-content" />
      <ScrollView contentContainerStyle={styles.page}>
        <View style={[styles.row, styles.left]}>
          <Button label="Back" id="back" enabled press={close} />
          <Text style={styles.heading}>{result.info.name}</Text>
        </View>
        <Text style={{ color: COLOURS[result.status] }}>{result.status} · {result.ms.toFixed(1)} ms</Text>
        {result.note !== null && <Text style={styles.small}>{result.note}</Text>}
        <View style={[styles.row, styles.left]}>
          <Choice label="Output" id="output" selected={tab === 'output'} press={() => setTab('output')} />
          <Choice label="Expected" id="expected" selected={tab === 'expected'} press={() => setTab('expected')} />
          {pictures !== null && <Choice label="Pictures" id="pictures" selected={tab === 'pictures'} press={() => setTab('pictures')} />}
        </View>
        {tab === 'pictures' && pictures !== null ? (
          <View onLayout={drawn}>
            {pictures.length === 0 && <Text style={styles.small}>Run the sample to draw its pictures.</Text>}
            {pictures.map(({ name, svg }) => (
              <View key={name} style={styles.picture}>
                <Text style={styles.small}>{name}</Text>
                <SvgXml xml={svg} width={width - 32} height={(width - 32) * aspect(svg)} />
              </View>
            ))}
          </View>
        ) : (
          <Text selectable style={styles.mono} onLayout={drawn}>{tab === 'expected' ? result.expected : result.output}</Text>
        )}
      </ScrollView>
    </View>
  );
}

/** Height over width, from the SVG's viewBox. */
function aspect(svg: string): number {
  const box = /viewBox=["']\s*[-\d.]+[\s,]+[-\d.]+[\s,]+([\d.]+)[\s,]+([\d.]+)/.exec(svg);
  return box ? Number(box[2]) / Number(box[1]) : 1;
}

function Button({ label, id, enabled, press }: { label: string; id: string; enabled: boolean; press: () => unknown }) {
  return (
    <Pressable
      testID={id}
      accessibilityRole="button"
      disabled={!enabled}
      style={[styles.button, !enabled && styles.disabled]}
      onPress={() => press()}>
      <Text style={styles.buttonText}>{label}</Text>
    </Pressable>
  );
}

/** One of a few, of which the selected one is filled and the others only outlined. */
function Choice({ label, id, selected, press }: { label: string; id: string; selected: boolean; press: () => void }) {
  return (
    <Pressable
      testID={id}
      accessibilityRole="button"
      accessibilityState={{ selected }}
      style={[styles.button, !selected && styles.outlined]}
      onPress={press}>
      <Text style={[styles.buttonText, !selected && styles.outlinedText]}>{label}</Text>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#fff' },
  page: { paddingTop: 56, paddingBottom: 48, paddingHorizontal: 16 },
  title: { fontSize: 22, fontWeight: '600', color: '#1f2328', marginBottom: 12 },
  heading: { fontSize: 17, color: '#1f2328' },
  row: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 12, marginVertical: 8 },
  left: { justifyContent: 'flex-start' },
  rule: { borderTopWidth: 1, borderColor: '#d0d7de', paddingTop: 16 },
  summary: { flex: 1, color: '#1f2328' },
  sample: { paddingVertical: 8 },
  name: { fontSize: 15, color: '#1f2328' },
  small: { fontSize: 13, color: '#57606a' },
  picture: { marginVertical: 8, gap: 4 },
  mono: { fontFamily: Platform.select({ ios: 'Menlo', default: 'monospace' }), fontSize: 12, color: '#1f2328' },
  button: { backgroundColor: '#1f6f6b', borderWidth: 1, borderColor: '#1f6f6b', borderRadius: 4, paddingHorizontal: 14, paddingVertical: 8 },
  disabled: { opacity: 0.4 },
  buttonText: { color: '#fff', fontSize: 14 },
  outlined: { backgroundColor: '#fff' },
  outlinedText: { color: '#1f6f6b' },
});
