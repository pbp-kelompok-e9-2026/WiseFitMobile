import 'package:material_ui/material_ui.dart';


import '../../models/carbon.dart';
import '../../services/carbon_api.dart';
import 'carbon_analyzer_page.dart';
import 'carbon_estimate_form_page.dart';
import 'carbon_estimates_page.dart';
import 'carbon_factors_page.dart';
import 'carbon_module_widgets.dart';
import 'carbon_numbers_page.dart';
import 'carbon_theme.dart';

enum CarbonSection { numbers, estimates, analyzer, factors }

/// Kerangka modul: app bar, drawer navigasi sesuai role, dan pergantian bagian.
class CarbonShell extends StatefulWidget {
  const CarbonShell({
    super.key,
    required this.api,
    required this.user,
    this.onLogout,
  });

  final CarbonApi api;
  final CarbonUser user;

  /// Jika diisi, keluar memakai sesi bersama aplikasi, bukan sesi modul ini.
  final Future<void> Function()? onLogout;

  @override
  State<CarbonShell> createState() => _CarbonShellState();
}

class _CarbonShellState extends State<CarbonShell> {
  late CarbonSection _section;
  int? _numbersItemId;
  int _version = 0; // naik setiap data berubah, agar halaman memuat ulang

  @override
  void initState() {
    super.initState();
    _section = widget.user.canUsePersonalPages
        ? CarbonSection.numbers
        : CarbonSection.analyzer;
  }

  String get _title => switch (_section) {
        CarbonSection.numbers => 'NUMBERS',
        CarbonSection.estimates => 'ESTIMATES',
        CarbonSection.analyzer => 'RUANG ANALYZER',
        CarbonSection.factors => 'FAKTOR EMISI',
      };

  void _go(CarbonSection section, {int? itemId}) {
    setState(() {
      _section = section;
      _numbersItemId = itemId;
    });
  }

  Future<void> _openForm([CarbonEstimate? item]) async {
    final saved = await openEstimateForm(context, widget.api, item: item);
    if (saved != true || !mounted) return;
    setState(() {
      _version++;
      _numbersItemId = item?.id;
    });
    showCarbonSnack(context, item == null ? 'Estimate added.' : 'Changes saved.');
  }

  Future<void> _logout() async {
    final ok = await confirmCarbon(
      context,
      title: 'Log out?',
      message: 'You will need to sign in again.',
      confirmLabel: 'Log out',
    );
    if (!ok) return;
    final shared = widget.onLogout;
    if (shared != null) {
      await shared();
    } else {
      await widget.api.logout();
    }
  }

  Widget _page() => switch (_section) {
        CarbonSection.numbers => CarbonNumbersPage(
            key: ValueKey('numbers-$_version-$_numbersItemId'),
            api: widget.api,
            initialItemId: _numbersItemId,
            onNewEstimate: _openForm,
            onEdit: _openForm,
            onOpenEstimates: () => _go(CarbonSection.estimates),
          ),
        CarbonSection.estimates => CarbonEstimatesPage(
            api: widget.api,
            refreshToken: _version,
            onNewEstimate: _openForm,
            onEdit: _openForm,
            onOpenNumbers: (id) => _go(CarbonSection.numbers, itemId: id),
          ),
        CarbonSection.analyzer => CarbonAnalyzerPage(
            api: widget.api,
            onOpenFactors: () => _go(CarbonSection.factors),
          ),
        CarbonSection.factors => CarbonFactorsPage(api: widget.api),
      };

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: CarbonColors.ivory,
        foregroundColor: CarbonColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(_title, style: CarbonText.eyebrow()),
        actions: [
          PopupMenuButton<String>(
            tooltip: user.username,
            color: CarbonColors.ivory,
            onSelected: (_) => _logout(),
            itemBuilder: (_) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Text(
                  '${user.username} · ${user.roleLabel}',
                  style: CarbonText.body(13, color: CarbonColors.inkSoft),
                ),
              ),
              PopupMenuItem<String>(
                value: 'logout',
                child: Text('Log out', style: CarbonText.body(14)),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: CarbonColors.ink,
                child: Text(
                  user.initial,
                  style: CarbonText.body(13, color: CarbonColors.ivory),
                ),
              ),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: CarbonColors.line),
        ),
      ),
      drawer: _drawer(user),
      body: SafeArea(top: false, child: _page()),
      floatingActionButton: _section == CarbonSection.estimates
          ? FloatingActionButton.extended(
              onPressed: _openForm,
              backgroundColor: CarbonColors.ink,
              foregroundColor: CarbonColors.ivory,
              icon: const Icon(Icons.add),
              label: Text('New estimate', style: CarbonText.body(14, color: CarbonColors.ivory)),
            )
          : null,
    );
  }

  Widget _drawer(CarbonUser user) {
    Widget tile(String label, CarbonSection section, {bool active = false}) =>
        ListTile(
          selected: active,
          selectedColor: CarbonColors.ivory,
          textColor: CarbonColors.onDark,
          title: Text(
            label.toUpperCase(),
            style: CarbonText.eyebrow(color: active ? CarbonColors.ivory : CarbonColors.onDark),
          ),
          trailing: active
              ? const Icon(Icons.circle, size: 8, color: CarbonColors.sage)
              : null,
          onTap: () {
            Navigator.of(context).pop();
            _go(section);
          },
        );

    return Drawer(
      backgroundColor: CarbonColors.ink,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'WiseFit',
                style: CarbonText.display(32, color: CarbonColors.ivory),
              ),
            ),
            const SizedBox(height: 24),
            if (user.canUsePersonalPages) ...[
              tile('Numbers', CarbonSection.numbers,
                  active: _section == CarbonSection.numbers),
              tile('Estimates', CarbonSection.estimates,
                  active: _section == CarbonSection.estimates),
            ],
            if (user.canOpenAnalyzer) ...[
              tile('Ruang Analyzer', CarbonSection.analyzer,
                  active: _section == CarbonSection.analyzer),
              tile('Faktor emisi', CarbonSection.factors,
                  active: _section == CarbonSection.factors),
            ],
            const Divider(color: CarbonColors.onDarkLine, height: 32),
            if (Navigator.of(context).canPop())
              ListTile(
                title: Text(
                  'KEMBALI KE MENU UTAMA',
                  style: CarbonText.eyebrow(color: CarbonColors.onDark),
                ),
                onTap: () {
                  Navigator.of(context).pop(); // tutup drawer
                  Navigator.of(context).pop(); // keluar dari modul
                },
              ),
            ListTile(
              title: Text(
                'LOG OUT',
                style: CarbonText.eyebrow(color: CarbonColors.onDark),
              ),
              onTap: () {
                Navigator.of(context).pop();
                _logout();
              },
            ),
          ],
        ),
      ),
    );
  }
}
