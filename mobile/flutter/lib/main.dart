// The BioLang samples on a phone: "Run all" runs each bundled sample (the
// desktop Dart sample, ported to return its output) and compares the output
// with expected/<area>/<sample>.txt the way tools/run_samples.py does. Tap a
// sample for its output and the expected output. "Check device" reports the
// engine, the ABI, how long large values take to cross, and whether a
// running eval can be interrupted. A sample that draws also shows the
// pictures it drew, with flutter_svg.

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'runner.dart';

void main() => runApp(const SamplesApp());

class SamplesApp extends StatelessWidget {
  const SamplesApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BioLang samples',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
    home: const SamplesPage(),
  );
}

class SamplesPage extends StatefulWidget {
  const SamplesPage({super.key});

  @override
  State<SamplesPage> createState() => _SamplesPageState();
}

class _SamplesPageState extends State<SamplesPage> {
  Samples? _samples;
  String? _loadError;
  final Map<String, SampleResult> _results = {};
  String? _running;
  bool _busy = false;
  int? _totalMicros;
  DeviceCheck? _check;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    Samples.load().then(
      (s) => setState(() => _samples = s),
      onError: (Object e) => setState(() => _loadError = '$e'),
    );
  }

  Future<void> _runAll() async {
    final samples = _samples!;
    setState(() {
      _busy = true;
      _results.clear();
      _totalMicros = null;
    });
    final watch = Stopwatch()..start();
    for (final info in samples.samples) {
      setState(() => _running = info.name);
      final r = await samples.run(info);
      setState(() => _results[info.name] = r);
    }
    setState(() {
      _busy = false;
      _running = null;
      _totalMicros = watch.elapsedMicroseconds;
    });
  }

  Future<void> _runOne(SampleInfo info) async {
    setState(() => _running = info.name);
    final r = await _samples!.run(info);
    setState(() {
      _results[info.name] = r;
      _running = null;
    });
  }

  Future<void> _deviceCheck() async {
    setState(() => _checking = true);
    final c = await deviceCheck();
    setState(() {
      _check = c;
      _checking = false;
    });
  }

  String get _summary {
    final counts = <Status, int>{};
    for (final r in _results.values) {
      counts[r.status] = (counts[r.status] ?? 0) + 1;
    }
    final parts = [
      for (final s in Status.values)
        if (counts[s] != null) '${counts[s]} ${statusText(s)}',
    ];
    final total = _totalMicros == null
        ? ''
        : ' in ${(_totalMicros! / 1e6).toStringAsFixed(1)} s';
    return '${_results.length} of ${_samples!.samples.length} run$total: ${parts.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final samples = _samples;
    return Scaffold(
      appBar: AppBar(title: const Text('BioLang samples')),
      body: _loadError != null
          ? Padding(padding: const EdgeInsets.all(16), child: Text(_loadError!))
          : samples == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _deviceSection(),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      FilledButton(
                        key: const Key('runAll'),
                        onPressed: _busy ? null : _runAll,
                        child: const Text('Run all'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _results.isEmpty
                              ? '${samples.samples.length} samples'
                              : _summary,
                          key: const Key('summary'),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final info in samples.samples) _sampleTile(info),
              ],
            ),
    );
  }

  Widget _deviceSection() {
    final check = _check;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Device check',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              OutlinedButton(
                key: const Key('check'),
                onPressed: _checking ? null : _deviceCheck,
                child: Text(_checking ? 'Checking...' : 'Check device'),
              ),
            ],
          ),
          if (check != null)
            for (final (label, value) in check.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('$label: $value'),
              ),
        ],
      ),
    );
  }

  Widget _sampleTile(SampleInfo info) {
    final r = _results[info.name];
    final status = r?.status ?? Status.notRun;
    final running = _running == info.name;
    return ListTile(
      key: Key('sample:${info.name}'),
      title: Text(info.name),
      subtitle: Text(
        r == null
            ? info.title
            : '${statusText(status)} · ${(r.micros / 1000).toStringAsFixed(0)} ms',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      leading: running
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(_icon(status), color: _colour(status)),
      onTap: r == null
          ? (_busy || running ? null : () => _runOne(info))
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SampleDetailPage(
                  result: r,
                  pictures: draws(info.name) ? readPictures(_samples!.root, info.name) : null,
                ),
              ),
            ),
      onLongPress: _busy || running ? null : () => _runOne(info),
    );
  }
}

IconData _icon(Status s) => switch (s) {
  Status.pass || Status.passRounding => Icons.check_circle,
  Status.knownMismatch => Icons.info,
  Status.mismatch || Status.error => Icons.cancel,
  Status.na => Icons.remove_circle_outline,
  Status.notRun => Icons.radio_button_unchecked,
};

Color? _colour(Status s) => switch (s) {
  Status.pass || Status.passRounding => Colors.green.shade700,
  Status.knownMismatch => Colors.amber.shade800,
  Status.mismatch || Status.error => Colors.red.shade700,
  _ => null,
};

/// One sample's result: its status and time, then its output, the expected
/// output and, for a sample that draws, the pictures it drew.
class SampleDetailPage extends StatelessWidget {
  const SampleDetailPage({super.key, required this.result, this.pictures, this.initialTab = 0});
  final SampleResult result;

  /// A drawing sample's pictures as (file name, SVG), else null: no Pictures tab.
  final List<(String, String)>? pictures;
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    // 'monospace' is Android's name; iOS has Menlo.
    const mono = TextStyle(
      fontFamily: 'monospace',
      fontFamilyFallback: ['Menlo', 'Courier'],
      fontSize: 12,
    );
    final pictures = this.pictures;
    return DefaultTabController(
      length: pictures == null ? 2 : 3,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: Text(result.info.name),
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Output'),
              const Tab(text: 'Expected'),
              if (pictures != null) const Tab(text: 'Pictures'),
            ],
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${statusText(result.status)} · ${(result.micros / 1000).toStringAsFixed(1)} ms',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (result.note != null)
                    Text(
                      result.note!,
                      maxLines: 8,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: SelectableText(result.output, style: mono),
                  ),
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: SelectableText(result.expected, style: mono),
                  ),
                  if (pictures != null)
                    ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        if (pictures.isEmpty) const Text('Run the sample to draw its pictures.'),
                        for (final (name, svg) in pictures) ...[
                          Text(name, style: Theme.of(context).textTheme.bodySmall),
                          AspectRatio(aspectRatio: _aspect(svg), child: SvgPicture.string(svg)),
                          const SizedBox(height: 16),
                        ],
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Width over height, from the SVG's viewBox.
double _aspect(String svg) {
  final box = RegExp(r"""viewBox=["']\s*[-\d.]+[\s,]+[-\d.]+[\s,]+([\d.]+)[\s,]+([\d.]+)""").firstMatch(svg);
  return box == null ? 1 : double.parse(box[1]!) / double.parse(box[2]!);
}
