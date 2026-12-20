import 'package:material_ui/material_ui.dart';

import '../../widgets/placeholder_tab.dart';
import '../driver/my_commutes_screen.dart';
import '../profile/profile_screen.dart';

/// Main shell. Driving and riding sit side by side because roles are
/// chosen per trip, not per account.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  static const _tabs = <Widget>[
    MyCommutesScreen(),
    PlaceholderTab(title: 'Find a ride', plan: 3),
    PlaceholderTab(title: 'History', plan: 6),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps each tab's state (e.g. unsaved profile edits)
      // when switching between tabs.
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            selectedIcon: Icon(Icons.directions_car),
            label: 'Offer a ride',
          ),
          NavigationDestination(icon: Icon(Icons.search), label: 'Find a ride'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
