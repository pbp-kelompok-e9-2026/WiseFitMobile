import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/models/lifecycle.dart';
import 'package:wisefit_mobile/screens/lifecycle/lifecycle_form_sheet.dart';
import 'package:wisefit_mobile/screens/lifecycle/lifecycle_login_view.dart';
import 'package:wisefit_mobile/screens/lifecycle/lifecycle_theme.dart';
import 'package:wisefit_mobile/screens/lifecycle/lifecycle_widgets.dart';
import 'package:wisefit_mobile/services/lifecycle_api.dart';

/// Halaman Modul 4: Repair & Clothing Lifecycle (layar 07 Figma).
///
/// Menampilkan riwayat kondisi pakaian dari `/api/lifecycle/records/`,
/// filter rekomendasi, ubah status, edit, hapus, dan tombol "Catat kondisi"
/// yang membuka formulir (layar 08). Jika [sessionToken] dari login bersama
/// belum ada, halaman menampilkan form login milik modul ini.
class LifecyclePage extends StatefulWidget {
  const LifecyclePage({super.key, this.api, this.sessionToken, this.onLogout});

  /// Klien API dari luar (misalnya untuk test). Jika kosong, halaman membuat
  /// sendiri dan menutupnya saat halaman dibuang.
  final LifecycleApi? api;

  /// Token dari login bersama aplikasi, jika sudah tersedia.
  final String? sessionToken;

  /// Jika diisi, keluar mengakhiri sesi bersama aplikasi (bukan hanya sesi halaman ini).
  final Future<void> Function()? onLogout;

  @override
  State<LifecyclePage> createState() => _LifecyclePageState();
}

class _LifecyclePageState extends State<LifecyclePage> {
  late final LifecycleApi _api =
      widget.api ?? LifecycleApi(token: widget.sessionToken);
  late final bool _ownsApi = widget.api == null;

  Future<List<ConditionRecord>>? _recordsFuture;
  String? _filter;
  bool _wasLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _api.addListener(_onSessionChanged);
    _wasLoggedIn = _api.isLoggedIn;
    if (_wasLoggedIn) {
      _recordsFuture = _api.records();
    }
  }

  @override
  void dispose() {
    _api.removeListener(_onSessionChanged);
    if (_ownsApi) {
      _api.dispose();
    }
    super.dispose();
  }

  /// Dipanggil saat login atau logout, termasuk saat token kedaluwarsa (401).
  void _onSessionChanged() {
    if (!mounted || _api.isLoggedIn == _wasLoggedIn) {
      return;
    }
    setState(() {
      _wasLoggedIn = _api.isLoggedIn;
      _filter = null;
      _recordsFuture = _api.isLoggedIn ? _api.records() : null;
    });
  }

  Future<void> _reload() {
    final future = _api.records(recommendation: _filter);
    setState(() {
      _recordsFuture = future;
    });
    return future.then((_) {}, onError: (_) {});
  }

  void _selectFilter(String? recommendation) {
    if (_filter == recommendation) {
      return;
    }
    _filter = recommendation;
    _reload();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openForm([ConditionRecord? record]) async {
    final saved = await showLifecycleFormSheet(
      context,
      api: _api,
      record: record,
    );
    if (saved == null || !mounted) {
      return;
    }
    _showMessage(
      record == null
          ? 'Catatan ${saved.itemName} tersimpan. Rekomendasi: '
                '${saved.recommendationDisplay}.'
          : 'Catatan ${saved.itemName} diperbarui.',
    );
    _reload();
  }

  Future<void> _changeStatus(ConditionRecord record, String status) async {
    if (record.status == status) {
      return;
    }
    try {
      await _api.updateRecord(record.id, {'status': status});
      if (!mounted) {
        return;
      }
      _showMessage(
        'Status ${record.itemName}: '
        '${LifecycleChoices.labelOf(LifecycleChoices.statuses, status)}.',
      );
      _reload();
    } on LifecycleApiException catch (error) {
      if (mounted) {
        _showMessage(error.message);
      }
    }
  }

  Future<void> _delete(ConditionRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: LifecycleColors.ivory,
        title: Text('Hapus catatan?', style: LifecycleText.serif(26)),
        content: Text(
          'Catatan kondisi ${record.itemName} akan dihapus permanen.',
          style: LifecycleText.sans(14, color: LifecycleColors.inkSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal', style: LifecycleText.sans(14)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Hapus',
              style: LifecycleText.sans(
                14,
                color: LifecycleColors.repairText,
                weight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    try {
      await _api.deleteRecord(record.id);
      if (!mounted) {
        return;
      }
      _showMessage('Catatan ${record.itemName} dihapus.');
      _reload();
    } on LifecycleApiException catch (error) {
      if (mounted) {
        _showMessage(error.message);
      }
    }
  }

  PreferredSizeWidget _appBar() {
    final name = _api.username;
    return AppBar(
      backgroundColor: LifecycleColors.ivory,
      surfaceTintColor: Colors.transparent,
      foregroundColor: LifecycleColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 64,
      titleSpacing: 20,
      title: Text(
        'LIFECYCLE',
        style: LifecycleText.caps(11, color: LifecycleColors.ink),
      ),
      shape: const Border(bottom: BorderSide(color: LifecycleColors.line)),
      actions: [
        if (_api.isLoggedIn)
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: PopupMenuButton<String>(
              tooltip: 'Akun',
              color: LifecycleColors.ivory,
              onSelected: (_) => widget.onLogout != null
                  ? widget.onLogout!()
                  : _api.logout(),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'logout',
                  child: Text('Keluar', style: LifecycleText.sans(14)),
                ),
              ],
              child: CircleAvatar(
                radius: 16,
                backgroundColor: LifecycleColors.repairSoft,
                child: Text(
                  (name == null || name.isEmpty) ? 'U' : name[0].toUpperCase(),
                  style: LifecycleText.sans(13, weight: FontWeight.w500),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = _api.isLoggedIn;
    return Scaffold(
      backgroundColor: LifecycleColors.ivory,
      appBar: _appBar(),
      body: loggedIn ? _buildContent() : LifecycleLoginView(api: _api),
      floatingActionButton: loggedIn
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: LifecycleColors.ink,
              foregroundColor: LifecycleColors.ivory,
              shape: const StadiumBorder(),
              icon: const Icon(Icons.add),
              label: Text(
                'Catat kondisi',
                style: LifecycleText.sans(
                  14,
                  color: LifecycleColors.ivory,
                  weight: FontWeight.w500,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildContent() {
    return FutureBuilder<List<ConditionRecord>>(
      future: _recordsFuture,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final records = snapshot.data ?? const <ConditionRecord>[];

        final children = <Widget>[
          Text('05 — AFTER THE PURCHASE', style: LifecycleText.caps(11)),
          const SizedBox(height: 18),
          Text(
            "Don't let good clothes end too soon.",
            style: LifecycleText.serif(40),
          ),
          const SizedBox(height: 18),
          Text(
            'Catat kondisi pakaianmu, lalu WiseFit merekomendasikan apakah '
            'sebaiknya di-repair, reuse, atau recycle.',
            style: LifecycleText.sans(
              15,
              color: LifecycleColors.inkSoft,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          const LifecycleFlow(),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text('Riwayat kondisi', style: LifecycleText.serif(26)),
              ),
              if (snapshot.hasData)
                Text(
                  '${records.length} catatan',
                  style: LifecycleText.sans(
                    12,
                    color: LifecycleColors.inkSoft,
                    weight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                LifecyclePill(
                  label: 'Semua',
                  selected: _filter == null,
                  onTap: () => _selectFilter(null),
                ),
                for (final choice in LifecycleChoices.recommendations) ...[
                  const SizedBox(width: 8),
                  LifecyclePill(
                    label: choice.label,
                    selected: _filter == choice.value,
                    onTap: () => _selectFilter(choice.value),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
        ];

        if (loading) {
          children.add(
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: CircularProgressIndicator(color: LifecycleColors.ink),
              ),
            ),
          );
        } else if (snapshot.hasError) {
          final error = snapshot.error;
          children.add(
            _StateMessage(
              message: error is LifecycleApiException
                  ? error.message
                  : 'Gagal memuat riwayat kondisi.',
              actionLabel: 'Coba lagi',
              onAction: _reload,
            ),
          );
        } else if (records.isEmpty) {
          children.add(
            _StateMessage(
              message: _filter == null
                  ? 'Belum ada catatan kondisi. Tekan "Catat kondisi" untuk '
                        'mulai.'
                  : 'Belum ada catatan dengan rekomendasi ini.',
            ),
          );
        } else {
          for (final record in records) {
            children.add(
              _RecordCard(
                record: record,
                onStatusChanged: (status) => _changeStatus(record, status),
                onEdit: () => _openForm(record),
                onDelete: () => _delete(record),
              ),
            );
            children.add(const SizedBox(height: 18));
          }
        }

        return RefreshIndicator(
          color: LifecycleColors.ink,
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
            children: children,
          ),
        );
      },
    );
  }
}

/// Kartu satu catatan kondisi (Record Card di Figma).
class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.onStatusChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final ConditionRecord record;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LifecycleColors.white,
        border: Border.all(color: LifecycleColors.line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(record.itemName, style: LifecycleText.serif(22)),
              ),
              const SizedBox(width: 8),
              RecommendationBadge(recommendation: record.recommendation),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            record.summary,
            style: LifecycleText.sans(13, color: LifecycleColors.inkSoft),
          ),
          if (record.notes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              record.notes,
              style: LifecycleText.sans(12, color: LifecycleColors.inkSoft),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PopupMenuButton<String>(
                tooltip: 'Ubah status',
                color: LifecycleColors.ivory,
                onSelected: onStatusChanged,
                itemBuilder: (context) => LifecycleChoices.statuses
                    .map(
                      (choice) => PopupMenuItem<String>(
                        value: choice.value,
                        child: Text(
                          choice.label,
                          style: LifecycleText.sans(
                            14,
                            weight: choice.value == record.status
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                child: IgnorePointer(
                  child: LifecyclePill(
                    label: record.statusDisplay,
                    onTap: () {},
                    trailing: Text(
                      '▾',
                      style: LifecycleText.sans(12, weight: FontWeight.w500),
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: onEdit,
                    child: Text(
                      'Edit',
                      style: LifecycleText.sans(12, weight: FontWeight.w500),
                    ),
                  ),
                  TextButton(
                    onPressed: onDelete,
                    child: Text(
                      'Hapus',
                      style: LifecycleText.sans(
                        12,
                        color: LifecycleColors.repairText,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pesan untuk kondisi kosong atau gagal, dengan tombol opsional.
class _StateMessage extends StatelessWidget {
  const _StateMessage({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: LifecycleColors.line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: LifecycleText.sans(14, color: LifecycleColors.inkSoft),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            LifecyclePill(label: actionLabel!, onTap: onAction),
          ],
        ],
      ),
    );
  }
}
