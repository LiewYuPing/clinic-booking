import 'package:flutter/material.dart';

import 'screens/admin_screen.dart';
import 'screens/my_bookings_screen.dart';
import 'screens/services_screen.dart';

void main() {
  runApp(const ClinicApp());
}

class ClinicApp extends StatelessWidget {
  const ClinicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clinic Booking',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: const HomeShell(),
    );
  }
}

/// The three tabs at the bottom: Services, My Bookings and Clinic Admin.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  // A tab is rebuilt each time you open it, so it always shows fresh data.
  static const _pages = [ServicesScreen(), MyBookingsScreen(), AdminScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.medical_services_outlined), label: 'Services'),
          NavigationDestination(icon: Icon(Icons.event_note_outlined), label: 'My Bookings'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), label: 'Clinic Admin'),
        ],
      ),
    );
  }
}
