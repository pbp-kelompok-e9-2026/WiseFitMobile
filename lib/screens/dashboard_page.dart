import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/models/dashboard.dart';
import 'package:wisefit_mobile/models/worth_to_buy.dart';
import 'package:wisefit_mobile/services/dashboard_api.dart';
import 'package:wisefit_mobile/theme/wisefit_theme.dart';
import 'package:wisefit_mobile/widgets/feedback.dart';
import 'package:wisefit_mobile/screens/dashboard/eco_challenge_page.dart';
import 'package:wisefit_mobile/screens/dashboard/dashboard_form_screen.dart';
import 'package:wisefit_mobile/screens/dashboard/delete_account_screen.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.api});

  final DashboardApi api;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<DashboardSummary> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.summary();
  }

  Future<void> _reload() {
    final future = widget.api.summary();
    setState(() => _future = future);
    return future.then((_) {}, onError: (_) {});
  }

  Future<void> _openEditProfile(UserProfile profile) async {
    final saved = await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute(
        builder: (_) => DashboardFormScreen(api: widget.api, initial: profile),
      ),
    );
    if (saved != null && mounted) {
      showMessage(context, 'Profil diperbarui.');
      _reload();
    }
  }

  Future<void> _openChallenges() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => EcoChallengePage(api: widget.api)),
    );
    if (mounted) _reload();
  }

  Future<void> _openDeleteAccount() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => DeleteAccountScreen(
          api: widget.api,
          onDeleted: () {
            if (!mounted) return;
            Navigator.of(context).popUntil((route) => route.isFirst);
            showMessage(
              context,
              'Akun dihapus. Silakan login lagi lewat halaman login WiseFit.',
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('MY DASHBOARD'),
        backgroundColor: colorScheme.inversePrimary,
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<DashboardSummary>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: RetryMessage(
                error: snapshot.error!,
                onRetry: _reload,
              ),
            );
          }
          final summary = snapshot.data!;
          final stats = summary.stats;
          final profile = summary.profile;
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Halo, ${profile.fullName}!',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Selamat datang di pusat kendali portofolio fashion-mu. '
                  'Pantau statistik pakaian dan kelola profilmu di sini.',
                ),
                const SizedBox(height: 24),

                // === STATISTIK WARDROBE ===
                Text(
                  'Ringkasan Wardrobe',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _StatCard(
                      title: 'Total Item',
                      value: '${stats.itemCount}',
                      icon: Icons.checkroom,
                      color: Colors.blue,
                    ),
                    _StatCard(
                      title: 'Total Wears',
                      value: '${stats.wearsLogged}',
                      icon: Icons.repeat,
                      color: Colors.green,
                    ),
                    _StatCard(
                      title: 'Skor',
                      value: '${stats.sustainabilityScore}',
                      icon: Icons.eco,
                      color: Colors.orange,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // === DAMPAK ===
                Text(
                  'Dampakmu',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Money saved',
                        value: rupiah(stats.moneySaved),
                        icon: Icons.savings_outlined,
                        color: WiseFitStyle.olive,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'Carbon saved',
                        value: '${stats.carbonSavedKg.toStringAsFixed(1)} kg',
                        icon: Icons.cloud_outlined,
                        color: WiseFitStyle.sage,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Avg CPW',
                        value: rupiah(stats.avgCostPerWear),
                        icon: Icons.price_check,
                        color: WiseFitStyle.clay,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'Total Spent',
                        value: rupiah(stats.totalSpent),
                        icon: Icons.receipt_long_outlined,
                        color: WiseFitStyle.soft,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // === ECO CHALLENGE ===
                Text(
                  'Eco Challenge',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Card(
                  elevation: 1,
                  child: ListTile(
                    leading: Icon(
                      Icons.flag_outlined,
                      color: colorScheme.primary,
                    ),
                    title: const Text('Lihat & ikuti challenge'),
                    subtitle: Text(
                      '${stats.activeChallenges} aktif · '
                      '${stats.completedChallenges} selesai',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openChallenges,
                  ),
                ),
                const SizedBox(height: 24),

                // === PROFIL ===
                Text(
                  'Informasi Profil',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _FeatureCard(
                  icon: Icons.person_outline,
                  title: 'Data Akun',
                  description:
                      'Nama: ${profile.fullName}\nEmail: '
                      '${profile.email.isEmpty ? '-' : profile.email}',
                ),
                _FeatureCard(
                  icon: Icons.phone_outlined,
                  title: 'Kontak & Alamat',
                  description:
                      'Phone: ${profile.phone.isEmpty ? '-' : profile.phone}\n'
                      'Alamat: ${profile.address.isEmpty ? '-' : profile.address}',
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _openEditProfile(profile),
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit Profil'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _openDeleteAccount,
                  icon: const Icon(Icons.delete_forever, color: Colors.red),
                  label: const Text(
                    'Hapus Akun',
                    style: TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ==========================================
// KOMPONEN KUSTOM
// ==========================================

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Container(
        width: MediaQuery.of(context).size.width / 3.5,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(description),
      ),
    );
  }
}
