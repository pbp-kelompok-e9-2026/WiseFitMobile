import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/models/dashboard.dart';
import 'package:wisefit_mobile/services/dashboard_api.dart';
import 'package:wisefit_mobile/theme/wisefit_theme.dart';
import 'package:wisefit_mobile/widgets/feedback.dart';
import 'package:wisefit_mobile/screens/dashboard/eco_challenge_form_screen.dart';

class EcoChallengePage extends StatefulWidget {
  const EcoChallengePage({super.key, required this.api});

  final DashboardApi api;

  @override
  State<EcoChallengePage> createState() => _EcoChallengePageState();
}

class _EcoChallengePageState extends State<EcoChallengePage> {
  Future<List<EcoChallenge>>? _future;
  bool _joinedOnly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _future = widget.api.challenges(joinedOnly: _joinedOnly);
    });
  }

  void _toggleFilter(bool joined) {
    if (_joinedOnly == joined) return;
    _joinedOnly = joined;
    _load();
  }

  void _showMessage(String text) => showMessage(context, text);

  Future<void> _join(EcoChallenge challenge) async {
    try {
      await widget.api.joinChallenge(challenge.id);
      if (!mounted) return;
      _showMessage('Kamu mengikuti "${challenge.title}".');
      _load();
    } on DashboardApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _leave(EcoChallenge challenge) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari challenge?'),
        content: Text('Kamu akan keluar dari "${challenge.title}".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.api.leaveChallenge(challenge.id);
      if (!mounted) return;
      _showMessage('Kamu keluar dari "${challenge.title}".');
      _load();
    } on DashboardApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _updateProgress(EcoChallenge challenge) async {
    final controller = TextEditingController(
      text: challenge.myProgress.toString(),
    );
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update progres: ${challenge.title}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Progres (target ${challenge.target} ${challenge.unitLabel})',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
                if (value == null || value < 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Masukkan angka >= 0.')),
                );
                return;
                }
                Navigator.pop(ctx, value);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    try {
      await widget.api.updateProgress(challenge.id, result);
      if (!mounted) return;
      _showMessage('Progres diperbarui.');
      _load();
    } on DashboardApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _openCreate() async {
    final created = await Navigator.push<EcoChallenge>(
      context,
      MaterialPageRoute(
        builder: (_) => EcoChallengeFormScreen(api: widget.api),
      ),
    );
    if (created != null && mounted) {
      _showMessage('Challenge "${created.title}" dibuat.');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ECO CHALLENGE'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('Buat challenge'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: !_joinedOnly,
                  onSelected: (_) => _toggleFilter(false),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Diikuti'),
                  selected: _joinedOnly,
                  onSelected: (_) => _toggleFilter(true),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<EcoChallenge>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: RetryMessage(
                      error: snapshot.error!,
                      onRetry: _load,
                    ),
                  );
                }
                final items = snapshot.data ?? const <EcoChallenge>[];
                if (items.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada challenge. Tekan "Buat challenge" untuk '
                        'menambahkan (admin) atau cek lagi nanti.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => _load(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final challenge = items[index];
                      return _ChallengeCard(
                        challenge: challenge,
                        onJoin: () => _join(challenge),
                        onLeave: () => _leave(challenge),
                        onUpdate: () => _updateProgress(challenge),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({
    required this.challenge,
    required this.onJoin,
    required this.onLeave,
    required this.onUpdate,
  });

  final EcoChallenge challenge;
  final VoidCallback onJoin;
  final VoidCallback onLeave;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    challenge.title,
                    style: WiseFitStyle.display(22),
                  ),
                ),
                if (challenge.isCompleted)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: WiseFitStyle.sage,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'SELESAI',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.2,
                        color: WiseFitStyle.ink,
                      ),
                    ),
                  ),
              ],
            ),
            if (challenge.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                challenge.description,
                style: const TextStyle(color: WiseFitStyle.soft),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              '${challenge.participantCount} peserta · '
              '${challenge.startDate} → ${challenge.endDate}',
              style: const TextStyle(fontSize: 12, color: WiseFitStyle.soft),
            ),
            const SizedBox(height: 12),
            if (challenge.joined && !challenge.isLeft) ...[
              LinearProgressIndicator(
                value: challenge.progressRatio,
                minHeight: 8,
                backgroundColor: WiseFitStyle.deep,
              ),
              const SizedBox(height: 6),
              Text(
                '${challenge.myProgress} / ${challenge.target} '
                '${challenge.unitLabel}'
                '${challenge.myStatusLabel.isEmpty ? '' : ' · ${challenge.myStatusLabel}'}',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: challenge.isCompleted ? null : onUpdate,
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Update progres'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onLeave,
                    child: const Text('Keluar'),
                  ),
                ],
              ),
            ] else ...[
              Row(
                children: [
                  Text(
                    'Target: ${challenge.target} ${challenge.unitLabel}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: onJoin,
                    icon: const Icon(Icons.flag, size: 16),
                    label: Text(
                      challenge.isLeft ? 'Ikuti lagi' : 'Ikuti',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}