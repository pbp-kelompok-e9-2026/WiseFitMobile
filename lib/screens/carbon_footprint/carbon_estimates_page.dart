import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../models/carbon.dart';
import '../../services/carbon_api.dart';
import 'carbon_format.dart';
import 'carbon_module_widgets.dart';
import 'carbon_theme.dart';

/// Daftar estimasi milik user: cari (debounce), filter bahan, urutkan, scroll tanpa
/// henti (pagination), tarik untuk menyegarkan, dan hapus dengan UI optimistik.
class CarbonEstimatesPage extends StatefulWidget {
  const CarbonEstimatesPage({
    super.key,
    required this.api,
    required this.onNewEstimate,
    required this.onEdit,
    required this.onOpenNumbers,
    this.refreshToken = 0,
  });

  final CarbonApi api;
  final VoidCallback onNewEstimate;
  final void Function(CarbonEstimate item) onEdit;
  final void Function(int itemId) onOpenNumbers;

  /// Naikkan nilainya untuk memaksa daftar dimuat ulang (setelah simpan di form).
  final int refreshToken;

  @override
  State<CarbonEstimatesPage> createState() => _CarbonEstimatesPageState();
}

class _CarbonEstimatesPageState extends State<CarbonEstimatesPage> {
  static const _pageSize = 10;

  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  CarbonOptions? _options;
  final List<CarbonEstimate> _items = [];
  int _count = 0;
  int _page = 0;
  bool _hasNext = false;

  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  int _requestId = 0;

  String _material = '';
  String _sort = 'newest';
  final Set<int> _deleting = <int>{};

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadOptions();
    _reload();
  }

  @override
  void didUpdateWidget(CarbonEstimatesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _reload(silent: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    try {
      final options = await widget.api.options();
      if (mounted) setState(() => _options = options);
    } on CarbonApiException {
      // Filter bahan tidak tampil; daftar tetap bisa dipakai.
    }
  }

  // ------------------------------------------------------------ memuat data

  Future<void> _reload({bool silent = false}) async {
    final id = ++_requestId;
    if (!silent || _items.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final page = await widget.api.estimates(
        page: 1,
        pageSize: _pageSize,
        query: _search.text,
        material: _material,
        sort: _sort,
      );
      if (!mounted || id != _requestId) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page.items);
        _count = page.count;
        _page = page.page;
        _hasNext = page.hasNext;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
    } on CarbonApiException catch (e) {
      if (!mounted || id != _requestId) return;
      if (_items.isNotEmpty) {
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

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 240) _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasNext) return;
    final id = _requestId;
    setState(() => _loadingMore = true);
    try {
      final page = await widget.api.estimates(
        page: _page + 1,
        pageSize: _pageSize,
        query: _search.text,
        material: _material,
        sort: _sort,
      );
      if (!mounted || id != _requestId) return;
      setState(() {
        final known = _items.map((e) => e.id).toSet();
        _items.addAll(page.items.where((e) => !known.contains(e.id)));
        _count = page.count;
        _page = page.page;
        _hasNext = page.hasNext;
        _loadingMore = false;
      });
    } on CarbonApiException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() => _loadingMore = false);
      showCarbonSnack(context, e.message, error: true);
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _reload);
    setState(() {}); // memperbarui tombol hapus teks
  }

  // ---------------------------------------------------------------- hapus

  Future<void> _delete(CarbonEstimate item) async {
    final ok = await confirmCarbon(
      context,
      title: 'Delete this estimate?',
      message: '"${item.name}" will be removed from your list.',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (!ok || !mounted) return;

    // UI optimistik: baris langsung hilang, dikembalikan bila server menolak.
    final index = _items.indexWhere((e) => e.id == item.id);
    if (index < 0) return;
    setState(() {
      _items.removeAt(index);
      _count = _count > 0 ? _count - 1 : 0;
      _deleting.add(item.id);
    });
    try {
      await widget.api.deleteEstimate(item.id);
      if (!mounted) return;
      _deleting.remove(item.id);
      showCarbonSnack(context, 'Estimate deleted.');
      if (_items.isEmpty && _hasNext) _reload(silent: true);
    } on CarbonApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _deleting.remove(item.id);
        final at = index > _items.length ? _items.length : index;
        _items.insert(at, item);
        _count += 1;
      });
      showCarbonSnack(context, 'Could not delete: ${e.message}', error: true);
    }
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    return CarbonScroll(
      controller: _scroll,
      onRefresh: () => _reload(silent: true),
      children: [
        PageHead(
          eyebrow: '03 — Wear',
          title: 'Your estimates.',
          lede: 'Every piece you have calculated, with its footprint and score.',
          action: Align(
            alignment: Alignment.centerLeft,
            child: LinkAction(
              label: 'New estimate',
              arrow: true,
              onTap: widget.onNewEstimate,
            ),
          ),
        ),
        const SizedBox(height: 28),
        _filters(),
        const SizedBox(height: 20),
        ..._body(),
      ],
    );
  }

  Widget _filters() {
    final options = _options;
    return FieldGrid(
      maxColumns: 3,
      spacing: 24,
      runSpacing: 20,
      children: [
        CarbonField(
          label: 'Search',
          controller: _search,
          hint: 'Item name',
          textInputAction: TextInputAction.search,
          onChanged: _onSearchChanged,
          suffix: _search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    _search.clear();
                    _onSearchChanged('');
                  },
                ),
        ),
        PickerField<String>(
          label: 'Material',
          value: _material,
          hint: 'All materials',
          options: [
            const PickerOption<String>('', 'All materials'),
            if (options != null)
              for (final m in options.materials)
                PickerOption<String>(m.value, m.label),
          ],
          onChanged: (value) {
            setState(() => _material = value);
            _reload();
          },
        ),
        PickerField<String>(
          label: 'Sort',
          value: _sort,
          options: [
            if (options != null && options.sorts.isNotEmpty)
              for (final s in options.sorts) PickerOption<String>(s.value, s.label)
            else
              const PickerOption<String>('newest', 'Newest'),
          ],
          onChanged: (value) {
            setState(() => _sort = value);
            _reload();
          },
        ),
      ],
    );
  }

  List<Widget> _body() {
    if (_loading && _items.isEmpty) return const [CarbonLoading()];
    final error = _error;
    if (error != null && _items.isEmpty) {
      return [CarbonErrorView(error: error, onRetry: _reload)];
    }
    if (_items.isEmpty) return [_empty()];

    final options = _options;
    return [
      if (_loading)
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: LinearProgressIndicator(
            minHeight: 2,
            color: CarbonColors.sageDeep,
            backgroundColor: CarbonColors.track,
          ),
        ),
      Text(
        '$_count ${_count == 1 ? 'piece' : 'pieces'}',
        style: CarbonText.eyebrow(color: CarbonColors.inkSoft),
      ),
      const SizedBox(height: 8),
      for (final item in _items)
        _EstimateRow(
          key: ValueKey<int>(item.id),
          item: item,
          options: options,
          currency: options?.currency ?? 'Rp',
          busy: _deleting.contains(item.id),
          onOpen: () => widget.onOpenNumbers(item.id),
          onEdit: () => widget.onEdit(item),
          onDelete: () => _delete(item),
        ),
      if (_loadingMore) const CarbonLoading(),
      if (!_hasNext && !_loadingMore)
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Text(
            'End of the list.',
            textAlign: TextAlign.center,
            style: CarbonText.body(13, color: CarbonColors.inkSoft),
          ),
        ),
    ];
  }

  Widget _empty() {
    final filtered = _search.text.trim().isNotEmpty || _material.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(color: CarbonColors.ink, height: 1),
          const SizedBox(height: 20),
          Text(
            filtered ? 'Nothing matches.' : 'No estimates yet.',
            style: CarbonText.display(32),
          ),
          const SizedBox(height: 8),
          Text(
            filtered
                ? 'Try another search term or clear the material filter.'
                : 'Add your first piece to see its footprint and score.',
            style: CarbonText.body(15, color: CarbonColors.inkSoft),
          ),
          const SizedBox(height: 24),
          if (filtered)
            PillButton(
              label: 'Clear filters',
              outline: true,
              onPressed: () {
                _search.clear();
                setState(() => _material = '');
                _reload();
              },
            )
          else
            PillButton(label: 'New estimate', onPressed: widget.onNewEstimate),
        ],
      ),
    );
  }
}

class _EstimateRow extends StatelessWidget {
  const _EstimateRow({
    super.key,
    required this.item,
    required this.options,
    required this.currency,
    required this.busy,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final CarbonEstimate item;
  final CarbonOptions? options;
  final String currency;
  final bool busy;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final material = options?.materialLabel(item.material) ?? item.material;
    final category = options?.categoryLabel(item.category) ?? item.category;
    final cost = item.costPerWear;
    return Opacity(
      opacity: busy ? 0.4 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: CarbonColors.line)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onOpen,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, style: CarbonText.display(26, height: 1.1)),
                        const SizedBox(height: 4),
                        Text(
                          '$category · $material · ${formatNumber(item.weightKg, decimals: 2)} kg',
                          style: CarbonText.body(13, color: CarbonColors.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(formatKg(item.co2eKg), style: CarbonText.display(26)),
                      Text('CO₂E', style: CarbonText.eyebrow(color: CarbonColors.inkSoft)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            StatBar(percent: item.barPct, color: CarbonColors.olive),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                CarbonTag(
                  label: item.isClimatiq ? 'Climatiq' : 'Offline estimate',
                  background:
                      item.isClimatiq ? CarbonColors.sage : CarbonColors.ivoryDeep,
                ),
                Text(
                  'Score ${item.score}',
                  style: CarbonText.body(13, weight: FontWeight.w500),
                ),
                Text(
                  '${item.estimatedWears} wears'
                  '${cost == null ? '' : ' · $currency${formatNumber(cost)}/wear'}',
                  style: CarbonText.body(13, color: CarbonColors.inkSoft),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 20,
              children: [
                LinkAction(label: 'Numbers', onTap: busy ? null : onOpen),
                LinkAction(label: 'Edit', onTap: busy ? null : onEdit),
                LinkAction(
                  label: 'Delete',
                  color: CarbonColors.clay,
                  onTap: busy ? null : onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
