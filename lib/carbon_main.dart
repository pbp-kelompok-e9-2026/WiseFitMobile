import 'package:material_ui/material_ui.dart';


import 'screens/carbon_footprint/carbon_footprint_home_page.dart';

/// Entry mandiri untuk mencoba modul Carbon tanpa menu utama:
/// `flutter run -t lib/carbon_main.dart`
void main() => runApp(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'WiseFit Carbon',
        home: CarbonFootprintHomePage(),
      ),
    );
