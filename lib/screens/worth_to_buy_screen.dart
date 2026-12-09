import 'package:material_ui/material_ui.dart';

import '../models/worth_to_buy.dart';
import '../services/worth_to_buy_api.dart';
import '../widgets/feedback.dart';
import '../widgets/module_design.dart';
import '../theme/wisefit_theme.dart';
import 'analysis_detail_screen.dart';
import 'garment_form_screen.dart';
import 'carbon_footprint/carbon_footprint_home_page.dart';

enum AccountAction { signOut }

class WorthToBuyScreen extends StatefulWidget {
  const WorthToBuyScreen({super.key, required this.api, this.onDashboard});
  final WorthToBuyApi api;
  final VoidCallback? onDashboard;
  @override
  State<WorthToBuyScreen> createState() => _WorthToBuyScreenState();
}

class _WorthToBuyScreenState extends State<WorthToBuyScreen> {
  final search = TextEditingController();
  int tab = 0, page = 1;
  String query = '', category = '', status = '';
  bool busy = false;
  FormOptions? options;
  late Future<ResultPage<dynamic>> future;
  List<String> get tabs => [
    if (widget.api.user!.canAnalyze) 'Riwayat',
    if (widget.api.user!.canAnalyze) 'Katalog',
    if (widget.api.user!.canManageReferences) 'Referensi',
  ];
  bool get history => tabs[tab] == 'Riwayat';
  bool get workspace => tabs[tab] == 'Referensi';
  @override
  void initState() {
    super.initState();
    future = fetch();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<ResultPage<dynamic>> fetch() async {
    options ??= await widget.api.options();
    if (history) return widget.api.analyses(page);
    return widget.api.references(
      workspace: workspace,
      page: page,
      query: query,
      category: category,
      status: status,
    );
  }

  void reload({bool reset = false}) => setState(() {
    if (reset) page = 1;
    future = fetch();
  });

  Future<void> openForm({
    PurchaseAnalysis? analysis,
    ClothingReference? reference,
    bool fromCatalogue = false,
  }) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(
        builder: (_) => GarmentFormScreen(
          api: widget.api,
          reference: workspace && !fromCatalogue,
          id: fromCatalogue ? null : analysis?.id ?? reference?.id,
          initial:
              analysis?.inputs ??
              (fromCatalogue
                  ? reference?.analysisInitial
                  : reference?.inputs) ??
              {},
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (result is PurchaseAnalysis) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              AnalysisDetailScreen(api: widget.api, initial: result),
        ),
      );
      if (!mounted) return;
    }
    reload(reset: true);
  }

  Future<void> referenceAction(ClothingReference item, String action) async {
    if (action == 'edit') {
      await openForm(reference: item);
      return;
    }
    if (action == 'delete' &&
        (!await confirmDelete(context, item.name) || !mounted)) {
      return;
    }
    setState(() {
      busy = true;
    });
    try {
      if (action == 'delete') {
        await widget.api.deleteReference(item.id);
      } else {
        await widget.api.publish(item.id, !item.published);
      }
      if (mounted) {
        showMessage(
          context,
          action == 'delete'
              ? 'Referensi dihapus.'
              : 'Status publikasi diperbarui.',
        );
        reload(reset: true);
      }
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Future<void> openReference(ClothingReference item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text('${item.category} · ${rupiah(item.price)}'),
              const SizedBox(height: 16),
              if ((item.inputs['brand'] ?? '') != '')
                Text('Merek: ${item.inputs['brand']}'),
              if ((item.inputs['product_url'] ?? '') != '')
                SelectableText('Link: ${item.inputs['product_url']}'),
              if ((item.inputs['material'] ?? '') != '')
                Text(
                  'Bahan: ${item.inputs['material']} · ${item.inputs['weight_kg']} kg',
                ),
              Text('Sumber: ${item.source}'),
              if (item.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(item.notes),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  openForm(reference: item, fromCatalogue: true);
                },
                child: const Text('Gunakan untuk analisis'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> signOut() async {
    setState(() => busy = true);
    try {
      await widget.api.signOut();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void selectTab(int index) {
    setState(() {
      tab = index;
      page = 1;
      query = '';
      category = '';
      status = '';
      search.clear();
      future = fetch();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: history ? WiseFitStyle.deep : WiseFitStyle.paper,
    appBar: AppBar(
      backgroundColor: history ? WiseFitStyle.deep : WiseFitStyle.paper,
      title: const Text(
        'WORTH TO BUY',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      leading: Builder(
        builder: (context) => IconButton(
          tooltip: 'Menu Modul 2',
          icon: const Icon(Icons.menu, size: 18),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      actions: [
        if (widget.onDashboard != null)
          IconButton(
            tooltip: 'Kembali ke Dashboard',
            icon: const Icon(Icons.dashboard_outlined, size: 18),
            onPressed: widget.onDashboard,
          ),
        if (widget.api.user!.canAnalyze)
          IconButton(
            tooltip: 'Cari referensi',
            icon: const Icon(Icons.search, size: 18),
            onPressed: busy ? null : () => selectTab(tabs.indexOf('Katalog')),
          ),
        PopupMenuButton<AccountAction>(
          tooltip: 'Akun',
          enabled: !busy,
          onSelected: (_) => signOut(),
          itemBuilder: (_) => [
            PopupMenuItem<AccountAction>(
              enabled: false,
              child: Text(widget.api.user!.username),
            ),
            const PopupMenuItem(
              value: AccountAction.signOut,
              child: Text('Keluar'),
            ),
          ],
          icon: CircleAvatar(
            radius: 12,
            backgroundColor: WiseFitStyle.blush,
            child: Text(
              widget.api.user!.username.characters.first.toUpperCase(),
              style: const TextStyle(fontSize: 10, color: WiseFitStyle.ink),
            ),
          ),
        ),
        const SizedBox(width: 8),
      ],
    ),
    drawer: Drawer(
      backgroundColor: WiseFitStyle.ink,
      width: 280,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'WiseFit',
                style: WiseFitStyle.display(30)
                    .copyWith(color: WiseFitStyle.paper),
              ),
            ),
            for (var index = 0; index < tabs.length; index++)
              ListTile(
                selected: tab == index,
                selectedTileColor: Colors.white12,
                textColor: WiseFitStyle.paper,
                selectedColor: WiseFitStyle.paper,
                title: Text(tabs[index]),
                onTap: () {
                  Navigator.pop(context);
                  selectTab(index);
                },
              ),
            ListTile(
              textColor: WiseFitStyle.paper,
              title: const Text('Carbon Footprint'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const CarbonFootprintHomePage(),
                  ),
                );
              },
            ),
            const Spacer(),
            const Divider(color: Colors.white24),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                widget.api.user!.username,
                style: const TextStyle(color: WiseFitStyle.paper),
              ),
            ),
          ],
        ),
      ),
    ),
    bottomNavigationBar: tabs.length < 2
        ? null
        : SafeArea(
            top: false,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: WiseFitStyle.line)),
              ),
              child: Row(
                children: [
                  for (var index = 0; index < tabs.length; index++)
                    Expanded(
                      child: TextButton(
                        onPressed: busy ? null : () => selectTab(index),
                        child: Text(
                          tabs[index],
                          style: TextStyle(
                            color: tab == index
                                ? WiseFitStyle.ink
                                : WiseFitStyle.soft,
                            fontWeight: tab == index
                                ? FontWeight.w600
                                : FontWeight.w400,
                            decoration: tab == index
                                ? TextDecoration.underline
                                : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
    floatingActionButton: workspace
        ? FloatingActionButton.extended(
            onPressed: busy ? null : () => openForm(),
            icon: const Icon(Icons.add),
            label: const Text('Referensi baru'),
          )
        : null,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              Expanded(
                child: FutureBuilder<ResultPage<dynamic>>(
                  future: future,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: RetryMessage(
                          error: snapshot.error!,
                          onRetry: () => reload(),
                        ),
                      );
                    }
                    if (snapshot.connectionState != ConnectionState.done ||
                        !snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final result = snapshot.data!;
                    return RefreshIndicator(
                      onRefresh: () async {
                        reload();
                        try {
                          await future;
                        } on ApiException {
                          // The list's FutureBuilder displays the retry state.
                        }
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 12, bottom: 24),
                            child: ModuleIntro(
                              label: workspace
                                  ? '02 — Referensi Analyzer'
                                  : history
                                  ? '02 — Analyze'
                                  : '02 — Discover',
                              title: workspace
                                  ? 'Referensi untuk pilihan lebih bijak.'
                                  : history
                                  ? "The price isn't the whole story."
                                  : 'Fashion worth discovering.',
                              description: workspace
                                  ? 'Kelola draft dan terbitkan referensi ke katalog.'
                                  : history
                                  ? 'WiseFit turns a potential purchase into a clearer decision.'
                                  : 'Gunakan referensi untuk memulai analisis pribadi.',
                            ),
                          ),
                          if (!history) ...[
                            TextField(
                              controller: search,
                              decoration: InputDecoration(
                                labelText: 'Cari pakaian, merek, atau sumber',
                                suffixIcon: IconButton(
                                  tooltip: 'Cari',
                                  icon: const Icon(Icons.search, size: 18),
                                  onPressed: () {
                                    query = search.text.trim();
                                    reload(reset: true);
                                  },
                                ),
                              ),
                              onSubmitted: (value) {
                                query = value.trim();
                                reload(reset: true);
                              },
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (!history) ...[
                            DropdownButtonFormField<String>(
                              key: ValueKey('category-$tab-$category'),
                              initialValue: category,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Kategori',
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text('Semua kategori'),
                                ),
                                ...options!['categories'].map(
                                  (option) => DropdownMenuItem(
                                    value: option.value,
                                    child: Text(option.label),
                                  ),
                                ),
                              ],
                              onChanged: (value) {
                                category = value ?? '';
                                reload(reset: true);
                              },
                            ),
                            if (workspace)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Wrap(
                                  spacing: 8,
                                  children: [
                                    for (final entry in {
                                      '': 'Semua',
                                      'draft': 'Draft',
                                      'published': 'Terbit',
                                    }.entries)
                                      ChoiceChip(
                                        label: Text(entry.value),
                                        selected: status == entry.key,
                                        onSelected: (_) {
                                          status = entry.key;
                                          reload(reset: true);
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 16),
                          ],
                          if (!history) ...[
                            Text(
                              '${result.count} referensi',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (result.items.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 48),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.checkroom_outlined,
                                    size: 56,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    history
                                        ? 'Belum ada analisis.'
                                        : 'Belum ada referensi yang cocok.',
                                  ),
                                  if (history)
                                    const Text(
                                      'Mulai dari pakaian yang sedang kamu incar.',
                                    ),
                                ],
                              ),
                            ),
                          for (final item in result.items)
                            if (item is PurchaseAnalysis)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 20),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    AnalysisSummary(
                                      item: item,
                                      onTap: () async {
                                        await Navigator.push<void>(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                AnalysisDetailScreen(
                                                  api: widget.api,
                                                  initial: item,
                                                ),
                                          ),
                                        );
                                        if (mounted) reload();
                                      },
                                    ),
                                    if (item == result.items.first)
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: TextButton.icon(
                                          onPressed: busy
                                              ? null
                                              : () => openForm(),
                                          iconAlignment: IconAlignment.end,
                                          icon: const Icon(
                                            Icons.arrow_forward,
                                            size: 18,
                                          ),
                                          style: TextButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                          ),
                                          label: const Text(
                                            'Analisis baru',
                                            style: TextStyle(
                                              decoration:
                                                  TextDecoration.underline,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              )
                            else if (item is ClothingReference)
                              Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(16),
                                  title: Text(
                                    item.name,
                                    style: WiseFitStyle.display(24),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      '${item.category} · ${rupiah(item.price)}\n${item.source}${workspace ? '\n${item.published ? 'Terbit' : 'Draft'}' : ''}',
                                    ),
                                  ),
                                  onTap: () => workspace
                                      ? openForm(reference: item)
                                      : openReference(item),
                                  trailing: workspace
                                      ? PopupMenuButton<String>(
                                          enabled: !busy,
                                          onSelected: (action) =>
                                              referenceAction(item, action),
                                          itemBuilder: (_) => [
                                            const PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Edit'),
                                            ),
                                            PopupMenuItem(
                                              value: 'publication',
                                              child: Text(
                                                item.published
                                                    ? 'Tarik dari katalog'
                                                    : 'Terbitkan',
                                              ),
                                            ),
                                            const PopupMenuItem(
                                              value: 'delete',
                                              child: Text('Hapus'),
                                            ),
                                          ],
                                        )
                                      : const Icon(Icons.arrow_forward),
                                ),
                              ),
                          if (history && result.items.isEmpty)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: busy ? null : () => openForm(),
                                iconAlignment: IconAlignment.end,
                                icon: const Icon(Icons.arrow_forward, size: 18),
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                ),
                                label: const Text(
                                  'Analisis baru',
                                  style: TextStyle(
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ),
                          if (history && result.count > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: EditorialLabel(
                                '${result.count} analisis pribadi',
                              ),
                            ),
                          if (result.count > 0)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  tooltip: 'Halaman sebelumnya',
                                  onPressed: page > 1
                                      ? () {
                                          page--;
                                          reload();
                                        }
                                      : null,
                                  icon: const Icon(Icons.chevron_left),
                                ),
                                Text('Halaman $page'),
                                IconButton(
                                  tooltip: 'Halaman berikutnya',
                                  onPressed: result.hasNext
                                      ? () {
                                          page++;
                                          reload();
                                        }
                                      : null,
                                  icon: const Icon(Icons.chevron_right),
                                ),
                              ],
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
