import 'package:material_ui/material_ui.dart';

import '../dashboard_main.dart';
import '../services/worth_to_buy_api.dart';
import 'carbon_footprint/carbon_footprint_home_page.dart';
import 'garment_form_screen.dart';
import 'lifecycle_page.dart';
import 'wardrobe_page.dart';
import 'worth_to_buy_screen.dart';

/// Menu utama setelah login. Satu sesi (token) dibagikan ke semua modul:
/// Dashboard, Wardrobe, Lifecycle di tab bawah, serta Tambah Pakaian,
/// Worth to Buy, dan Carbon Footprint lewat drawer.
class MainMenu extends StatefulWidget {
  const MainMenu({super.key, required this.api});
  final WorthToBuyApi api;

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  static const _dark = Color(0xFF1C1917);

  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;

  // Tiap halaman punya AppBar sendiri, jadi menu utama tidak menambah AppBar.
  late final List<Widget> _pages = [
    DashboardMain(sessionToken: widget.api.sessionToken),
    WardrobePage(sessionToken: widget.api.sessionToken),
    LifecyclePage(
      sessionToken: widget.api.sessionToken,
      onLogout: widget.api.signOut,
    ),
  ];

  void _openPage(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }

  Future<void> _openWorthToBuy() async {
    final goToDashboard = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (routeContext) => WorthToBuyScreen(
          api: widget.api,
          onDashboard: () => Navigator.of(routeContext).pop(true),
        ),
      ),
    );
    if (goToDashboard == true && mounted) {
      setState(() => _selectedIndex = 0);
    }
  }

  void _onDrawerItemTapped(String routeName) {
    Navigator.pop(context); // tutup drawer dulu
    switch (routeName) {
      case 'garment_form':
        _openPage(GarmentFormScreen(api: widget.api));
      case 'worth_to_buy':
        _openWorthToBuy();
      case 'carbon':
        _openPage(
          CarbonFootprintHomePage(
            sessionToken: widget.api.sessionToken,
            onLogout: widget.api.signOut,
          ),
        );
    }
  }

  Future<void> _confirmSignOut() async {
    Navigator.pop(context); // tutup drawer
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text('Kamu perlu masuk lagi untuk memakai aplikasi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) await widget.api.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final username = widget.api.user?.username ?? '';
    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: _dark),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text(
                    'WiseFit',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (username.isNotEmpty)
                    Text(
                      username,
                      style: const TextStyle(color: Colors.white70),
                    ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.add_box_outlined),
              title: const Text('Tambah Pakaian'),
              onTap: () => _onDrawerItemTapped('garment_form'),
            ),
            ListTile(
              leading: const Icon(Icons.calculate_outlined),
              title: const Text('Worth to Buy'),
              onTap: () => _onDrawerItemTapped('worth_to_buy'),
            ),
            ListTile(
              leading: const Icon(Icons.eco_outlined),
              title: const Text('Carbon Footprint'),
              onTap: () => _onDrawerItemTapped('carbon'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Keluar'),
              onTap: _confirmSignOut,
            ),
          ],
        ),
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        selectedItemColor: _dark,
        unselectedItemColor: Colors.black54,
        onTap: (index) {
          if (index == 3) {
            _scaffoldKey.currentState?.openDrawer();
            return;
          }
          setState(() => _selectedIndex = index);
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.checkroom),
            label: 'Wardrobe',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.recycling),
            label: 'Lifecycle',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.menu), label: 'Lainnya'),
        ],
      ),
    );
  }
}
