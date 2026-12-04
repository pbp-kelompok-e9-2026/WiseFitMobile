import 'package:material_ui/material_ui.dart';


import '../../models/carbon.dart';
import '../../services/carbon_api.dart';
import 'carbon_format.dart';
import 'carbon_module_widgets.dart';
import 'carbon_theme.dart';

/// Halaman Numbers: angka satu item (jumlah pemakaian, biaya per pemakaian,
/// emisi CO₂e, dan skor keberlanjutan). Data dari `GET /api/carbon/numbers/`.
class CarbonNumbersPage extends StatefulWidget {
  const CarbonNumbersPage({
    super.key,
    required this.api,
    required this.onNewEstimate,
    required this.onEdit,
    required this.onOpenEstimates,
    this.initialItemId,
  });

  final CarbonApi api;
  final int? initialItemId;
  final VoidCallback onNewEstimate;
  final void Function(CarbonEstimate item) onEdit;
  final VoidCallback onOpenEstimates;

  @override
  State<CarbonNumbersPage> createState() => _CarbonNumbersPageState();
}

class _CarbonNumbersPageState extends State<CarbonNumbersPage> {
  NumbersData? _data;
  Object? _error;
  bool _loading = true;
  int? _itemId;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _itemId = widget.initialItemId;
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    final id = ++_requestId;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await widget.api.numbers(itemId: _itemId);
      if (!mounted || id != _requestId) return;
      setState(() {
        _data = data;
        _error = null;
        _loading = false;
        _itemId = data.item?.id;
      });
    } on CarbonApiException catch (e) {
      if (!mounted || id != _requestId) return;
      if (_data != null) {
        // Data lama tetap tampil; cukup beri tahu bahwa pembaruan gagal.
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

  @override
  Widget build(BuildContext context) {
    return CarbonScroll(
      onRefresh: () => _load(silent: true),
      children: [
        const PageHead(
          eyebrow: '03 — Wear',
          title: 'Numbers behind the clothes.',
          lede:
              'Sustainability data, set like a fashion editorial instead of a spreadsheet.',
        ),
        const SizedBox(height: 32),
        if (_loading && _data != null)
          const Padding(
            padding: EdgeInsets.only(bottom: 20),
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

  List<Widget> _body() {
    if (_loading && _data == null) return const [CarbonLoading()];
    final error = _error;
    if (error != null && _data == null) {
      return [CarbonErrorView(error: error, onRetry: _load)];
    }
    final data = _data;
    if (data == null) return const [];

    final item = data.item;
    final stats = data.stats;
    if (item == null || stats == null) {
      return [
        const Divider(color: CarbonColors.ink, height: 1),
        const SizedBox(height: 20),
        Text(
          'No estimates yet.',
          style: CarbonText.display(32),
        ),
        const SizedBox(height: 8),
        Text(
          'Add a piece of clothing and we calculate its footprint, cost per wear and score.',
          style: CarbonText.body(15, color: CarbonColors.inkSoft),
        ),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerLeft,
          child: PillButton(label: 'New estimate', onPressed: widget.onNewEstimate),
        ),
      ];
    }

    final cost = stats.costPerWear;
    return [
      if (data.items.length > 1) ...[
        PickerField<int>(
          label: 'Item',
          value: _itemId,
          options: [for (final i in data.items) PickerOption<int>(i.id, i.name)],
          onChanged: (id) {
            _itemId = id;
            _load();
          },
        ),
        const SizedBox(height: 28),
      ],
      LayoutBuilder(
        builder: (context, constraints) {
          const gap = 20.0;
          final columns = constraints.maxWidth >= 640 ? 4 : 2;
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          Widget cell(Widget child) => SizedBox(width: width, child: child);
          return Wrap(
            spacing: gap,
            runSpacing: 28,
            children: [
              cell(
                StatBlock(
                  value: '${stats.wears}',
                  label: 'Estimated wears',
                  footer: WearDots(dots: stats.dots),
                ),
              ),
              cell(
                StatBlock(
                  prefix: cost == null ? null : data.currency,
                  value: cost == null ? '—' : formatNumber(cost),
                  label: 'Cost per wear',
                  footer: StatBar(
                    percent: stats.costPct,
                    color: CarbonColors.clay,
                  ),
                ),
              ),
              cell(
                StatBlock(
                  value: formatKg(stats.carbonKg),
                  label: 'CO₂e',
                  footer: StatBar(
                    percent: stats.carbonPct,
                    color: CarbonColors.olive,
                  ),
                ),
              ),
              cell(
                StatBlock(
                  value: '${stats.score}',
                  label: 'Sustainability score',
                  footer: StatBar(
                    percent: stats.scorePct,
                    color: CarbonColors.sageDeep,
                  ),
                ),
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 28),
      Wrap(
        spacing: 16,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(item.name, style: CarbonText.body(15, weight: FontWeight.w500)),
          CarbonTag(
            label: item.isClimatiq ? 'Climatiq' : 'Offline estimate',
            background:
                item.isClimatiq ? CarbonColors.sage : CarbonColors.ivoryDeep,
          ),
          LinkAction(label: 'Edit', onTap: () => widget.onEdit(item)),
          LinkAction(
            label: 'All estimates',
            arrow: true,
            onTap: widget.onOpenEstimates,
          ),
        ],
      ),
      const SizedBox(height: 20),
      Text(
        'Carbon figures come from Climatiq (CEDA 2025, Indonesia, spend-based) '
        'when a price is given. Items without a price are estimated from weight '
        'and material.',
        style: CarbonText.body(13, color: CarbonColors.inkSoft, height: 1.5),
      ),
    ];
  }
}
