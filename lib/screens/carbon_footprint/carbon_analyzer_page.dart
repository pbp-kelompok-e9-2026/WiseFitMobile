import 'package:material_ui/material_ui.dart';


import '../../models/carbon.dart';
import '../../services/carbon_api.dart';
import 'carbon_format.dart';
import 'carbon_module_widgets.dart';
import 'carbon_theme.dart';

/// Ruang Analyzer: ringkasan semua estimasi (khusus role analyzer/superuser).
class CarbonAnalyzerPage extends StatefulWidget {
  const CarbonAnalyzerPage({
    super.key,
    required this.api,
    required this.onOpenFactors,
  });

  final CarbonApi api;
  final VoidCallback onOpenFactors;

  @override
  State<CarbonAnalyzerPage> createState() => _CarbonAnalyzerPageState();
}

class _CarbonAnalyzerPageState extends State<CarbonAnalyzerPage> {
  CarbonOptions? _options;
  CarbonAnalysis? _data;
  Object? _error;
  bool _loading = true;
  int _requestId = 0;

  String _material = '';
  String _category = '';
  String _source = '';

  @override
  void initState() {
    super.initState();
    widget.api.options().then((o) {
      if (mounted) setState(() => _options = o);
    }).catchError((Object _) {});
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    final id = ++_requestId;
    if (!silent) setState(() => _loading = true);
    try {
      final data = await widget.api.analysis(
        material: _material,
        category: _category,
        source: _source,
      );
      if (!mounted || id != _requestId) return;
      setState(() {
        _data = data;
        _error = null;
        _loading = false;
      });
    } on CarbonApiException catch (e) {
      if (!mounted || id != _requestId) return;
      if (_data != null) {
        setState(() => _loading = false);
        showCarbonSnack(context, e.message, error: true);
        return;
      }
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _reset() {
    setState(() {
      _material = '';
      _category = '';
      _source = '';
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return CarbonScroll(
      onRefresh: () => _load(silent: true),
      children: [
        PageHead(
          eyebrow: 'Ruang Analyzer',
          title: 'Semua estimasi,',
          italicTitle: 'dalam satu gambaran.',
          lede: 'Ringkasan emisi dari seluruh estimasi pengguna, '
              'bisa disaring per bahan, kategori, dan sumber data.',
          action: Align(
            alignment: Alignment.centerLeft,
            child: PillButton(
              label: 'Atur faktor emisi ↗',
              outline: true,
              onPressed: widget.onOpenFactors,
            ),
          ),
        ),
        const SizedBox(height: 28),
        _filters(),
        const SizedBox(height: 28),
        if (_loading && _data != null)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: LinearProgressIndicator(
              minHeight: 2,
              color: CarbonColors.sageDeep,
              backgroundColor: CarbonColors.track,
            ),
          ),
        ..._body(),
      ],
    );
  }

  Widget _filters() {
    final o = _options;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldGrid(
          maxColumns: 3,
          spacing: 24,
          runSpacing: 20,
          children: [
            PickerField<String>(
              label: 'Bahan',
              value: _material,
              hint: 'Semua bahan',
              options: [
                const PickerOption<String>('', 'Semua bahan'),
                if (o != null)
                  for (final m in o.materials) PickerOption<String>(m.value, m.label),
              ],
              onChanged: (v) {
                setState(() => _material = v);
                _load();
              },
            ),
            PickerField<String>(
              label: 'Kategori',
              value: _category,
              hint: 'Semua kategori',
              options: [
                const PickerOption<String>('', 'Semua kategori'),
                if (o != null)
                  for (final c in o.categories) PickerOption<String>(c.value, c.label),
              ],
              onChanged: (v) {
                setState(() => _category = v);
                _load();
              },
            ),
            PickerField<String>(
              label: 'Sumber data',
              value: _source,
              hint: 'Semua sumber',
              options: [
                const PickerOption<String>('', 'Semua sumber'),
                if (o != null)
                  for (final s in o.sources) PickerOption<String>(s.value, s.label),
              ],
              onChanged: (v) {
                setState(() => _source = v);
                _load();
              },
            ),
          ],
        ),
        if (_material.isNotEmpty || _category.isNotEmpty || _source.isNotEmpty)
          LinkAction(label: 'Reset', onTap: _reset),
      ],
    );
  }

  List<Widget> _body() {
    if (_loading && _data == null) return const [CarbonLoading()];
    final error = _error;
    if (error != null && _data == null) {
      return [CarbonErrorView(error: error, onRetry: _load, retryLabel: 'Coba lagi')];
    }
    final a = _data;
    if (a == null) return const [];
    if (a.total == 0) {
      return [
        const Divider(color: CarbonColors.ink, height: 1),
        const SizedBox(height: 20),
        Text('Belum ada data.', style: CarbonText.display(32)),
        const SizedBox(height: 8),
        Text(
          a.filtered
              ? 'Tidak ada estimasi yang cocok dengan filter ini.'
              : 'Estimasi akan muncul di sini setelah pengguna menambahkannya.',
          style: CarbonText.body(15, color: CarbonColors.inkSoft),
        ),
      ];
    }
    return [
      LayoutBuilder(builder: (context, c) {
        const gap = 20.0;
        final cols = c.maxWidth >= 640 ? 4 : 2;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        Widget cell(Widget child) => SizedBox(width: w, child: child);
        return Wrap(spacing: gap, runSpacing: 28, children: [
          cell(StatBlock(value: formatNumber(a.total.toDouble(), id: true), label: 'Estimasi')),
          cell(StatBlock(value: formatNumber(a.users.toDouble(), id: true), label: 'Pengguna')),
          cell(StatBlock(
            value: formatKg(a.avgCo2e, id: true),
            label: 'Rata-rata CO₂e',
            footer: StatBar(percent: 100 - a.avgScore, color: CarbonColors.olive),
          )),
          cell(StatBlock(
            value: '${a.avgScore}',
            label: 'Skor rata-rata',
            footer: StatBar(percent: a.avgScore, color: CarbonColors.sageDeep),
          )),
        ]);
      }),
      const SizedBox(height: 16),
      Text(
        'Climatiq ${a.climatiqPct}% · Estimasi offline ${a.fallbackPct}%',
        style: CarbonText.body(13, color: CarbonColors.inkSoft),
      ),
      const SizedBox(height: 40),
      const SectionHeading(number: '01', title: 'Per bahan'),
      const SizedBox(height: 16),
      ..._groups(a.byMaterial),
      const SizedBox(height: 40),
      const SectionHeading(number: '02', title: 'Per kategori'),
      const SizedBox(height: 16),
      ..._groups(a.byCategory),
      const SizedBox(height: 40),
      const SectionHeading(number: '03', title: 'Sebaran skor'),
      const SizedBox(height: 16),
      _scoreSpread(a),
      const SizedBox(height: 40),
      const SectionHeading(number: '04', title: 'Emisi per pemakaian tertinggi'),
      const SizedBox(height: 8),
      for (final t in a.top) _topRow(t),
    ];
  }

  List<Widget> _groups(List<GroupStat> groups) => [
        for (final g in groups)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(g.label, style: CarbonText.body(15, weight: FontWeight.w500)),
                  ),
                  Text(
                    '${g.count} item · ${formatKg(g.avgCo2e, id: true)}',
                    style: CarbonText.body(13, color: CarbonColors.inkSoft),
                  ),
                ]),
                const SizedBox(height: 8),
                StatBar(percent: g.barPct, color: CarbonColors.olive),
              ],
            ),
          ),
      ];

  Widget _scoreSpread(CarbonAnalysis a) {
    Widget cell(String label, int n, Color color) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(height: 6, color: color),
            const SizedBox(height: 8),
            Text('$n', style: CarbonText.display(34)),
            Text(label.toUpperCase(), style: CarbonText.eyebrow(color: CarbonColors.inkSoft)),
          ]),
        );
    return Row(children: [
      cell('Rendah', a.scoreLow, CarbonColors.clay),
      const SizedBox(width: 12),
      cell('Sedang', a.scoreMid, CarbonColors.claySoft),
      const SizedBox(width: 12),
      cell('Tinggi', a.scoreHigh, CarbonColors.sageDeep),
    ]);
  }

  Widget _topRow(TopEmission t) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: CarbonColors.line)),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                '${t.categoryLabel} · ${t.materialLabel}',
                style: CarbonText.body(15, weight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(
                '${t.source == 'climatiq' ? 'Climatiq' : 'Offline'} · skor ${t.score}',
                style: CarbonText.body(13, color: CarbonColors.inkSoft),
              ),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(formatKg(t.perWear, decimals: 2, id: true), style: CarbonText.display(24)),
            Text('per pakai', style: CarbonText.body(12, color: CarbonColors.inkSoft)),
          ]),
        ]),
      );
}
