import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/dashboard_main.dart'; 
import 'wardrobe_page.dart';
import 'lifecycle_page.dart';
import 'garment_form_screen.dart';
import 'worth_to_buy_screen.dart';
import '../services/worth_to_buy_api.dart';
import 'package:wisefit_mobile/screens/carbon_footprint/carbon_footprint_home_page.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key, required this.api});
  final WorthToBuyApi api;

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  int _selectedIndex = 0;

  // Daftar halaman utama (Modul 1, Dashboard, Modul 4)
late final List<Widget> _pages = [
  DashboardMain(sessionToken: widget.api.sessionToken),
  const WardrobePage(),
  const LifecyclePage(),
];

  // Fitur tambahan yang ditaruh di Drawer biar gak penuhin layar
  void _onDrawerItemTapped(String routeName, BuildContext context) {
    Navigator.pop(context); // Tutup drawer dulu

    Widget page;
    switch (routeName) {
      case 'garment_form':
        page = GarmentFormScreen(api: widget.api);
        break;
      case 'worth_to_buy':
        page = WorthToBuyScreen(api: widget.api);
        break;
      case 'analysis_detail':
        page = WorthToBuyScreen(api: widget.api);
        break;
      case 'carbon':
        page = const CarbonFootprintHomePage();
        break;
      default:
        return;
    }

    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'EcoWardrobe', // Ganti dengan nama aplikasi kelompokmu
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF1C1917), // Warna tema gelap
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      // Drawer buat fitur-fitur sekunder
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF1C1917)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Menu Tambahan',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.add_box_outlined),
              title: const Text('Tambah Pakaian'),
              onTap: () => _onDrawerItemTapped('garment_form', context),
            ),
            ListTile(
              leading: const Icon(Icons.calculate_outlined),
              title: const Text('Worth to Buy'),
              onTap: () => _onDrawerItemTapped('worth_to_buy', context),
            ),
            ListTile(
              leading: const Icon(Icons.insights_outlined),
              title: const Text('Riwayat analisis'),
              onTap: () => _onDrawerItemTapped('analysis_detail', context),
            ),
            ListTile(
              leading: const Icon(Icons.eco_outlined),
              title: const Text('Carbon Footprint'),
              onTap: () => _onDrawerItemTapped('carbon', context),
            ),
          ],
        ),
      ),
      // Body berubah sesuai tab yang dipilih
      body: _pages[_selectedIndex],

      // Navigasi bawah
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        selectedItemColor: const Color(0xFF1C1917),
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
        ],
      ),
    );
  }
}
