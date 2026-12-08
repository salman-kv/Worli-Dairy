import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme.dart';
import '../../models/profile.dart';
import '../auth/bloc/auth_bloc.dart';
import 'view/admin_widgets.dart';
import 'view/complaints_page.dart';
import 'view/customers_page.dart';
import 'view/demand_page.dart';
import 'view/home_page.dart';
import 'view/offers_page.dart';
import 'view/products_page.dart';
import 'view/reports_page.dart';
import 'view/riders_page.dart';
import 'view/settings_page.dart';

/// One menu entry of the admin panel.
class _Section {
  final String label;
  final IconData icon;
  final Widget page;
  const _Section(this.label, this.icon, this.page);
}

const _sections = [
  _Section('Home', Icons.dashboard_outlined, HomePage()),
  _Section('Demand', Icons.inventory_2_outlined, DemandPage()),
  _Section('Products', Icons.local_drink_outlined, ProductsPage()),
  _Section('Customers', Icons.people_outline, CustomersPage()),
  _Section('Riders', Icons.two_wheeler, RidersPage()),
  _Section('Offers', Icons.local_offer_outlined, OffersPage()),
  _Section('Complaints', Icons.report_problem_outlined, ComplaintsPage()),
  _Section('Reports', Icons.bar_chart, ReportsPage()),
  _Section('Settings', Icons.settings_outlined, SettingsPage()),
];

/// The admin panel. A side rail on wide screens (web), a drawer on phones.
class AdminShell extends StatefulWidget {
  final Profile profile;
  const AdminShell({super.key, required this.profile});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  void _logout() => context.read<AuthBloc>().add(LogoutPressed());

  /// The page for the selected section. The key makes its Cubit start fresh.
  Widget get _page => ContentColumn(key: ValueKey(_index), child: _sections[_index].page);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 800;
      return wide ? _wideLayout() : _narrowLayout();
    });
  }

  Widget _wideLayout() {
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: IntrinsicHeight(
                    child: NavigationRail(
                      selectedIndex: _index,
                      onDestinationSelected: (i) => setState(() => _index = i),
                      labelType: NavigationRailLabelType.all,
                      backgroundColor: Colors.white,
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(children: [
                          const Icon(Icons.water_drop, color: AppColors.green, size: 32),
                          const SizedBox(height: 4),
                          Text(widget.profile.name, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ]),
                      ),
                      trailing: Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: IconButton(onPressed: _logout, icon: const Icon(Icons.logout), tooltip: 'Log out'),
                          ),
                        ),
                      ),
                      destinations: [
                        for (final s in _sections) NavigationRailDestination(icon: Icon(s.icon), label: Text(s.label)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: _page),
          ],
        ),
      ),
    );
  }

  Widget _narrowLayout() {
    return Scaffold(
      appBar: AppBar(
        // Each page prints its own big title, so the bar shows the brand instead.
        title: const Text('Worli Dairy admin'),
        actions: [IconButton(onPressed: _logout, icon: const Icon(Icons.logout), tooltip: 'Log out')],
      ),
      drawer: NavigationDrawer(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          Navigator.of(context).pop(); // close the drawer after choosing a section
        },
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 16, 12),
            child: Text('Worli Dairy admin', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          ),
          for (final s in _sections) NavigationDrawerDestination(icon: Icon(s.icon), label: Text(s.label)),
        ],
      ),
      body: _page,
    );
  }
}
