import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/brand.dart';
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
  /// Switching sections cross-fades the old and new page.
  Widget get _page => AnimatedSwitcher(
    duration: const Duration(milliseconds: 250),
    layoutBuilder: (current, previous) =>
        Stack(fit: StackFit.expand, alignment: Alignment.topCenter, children: [...previous, ?current]),
    child: ContentColumn(key: ValueKey(_index), child: _sections[_index].page),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 800;
        return wide ? _wideLayout() : _narrowLayout();
      },
    );
  }

  /// Wide screens: a white rounded side panel with the logo, pages on the right.
  Widget _wideLayout() {
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            Container(
              width: 248,
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  const Padding(padding: EdgeInsets.fromLTRB(20, 24, 20, 4), child: BrandLogo(height: 64)),
                  const Text('Admin', style: TextStyle(fontSize: 13, color: AppColors.muted, letterSpacing: 1.2)),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        for (var i = 0; i < _sections.length; i++)
                          _NavItem(
                            section: _sections[i],
                            selected: i == _index,
                            onTap: () => setState(() => _index = i),
                          ),
                      ],
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                    title: Text(
                      widget.profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    trailing: IconButton(onPressed: _logout, icon: const Icon(Icons.logout), tooltip: 'Log out'),
                  ),
                ],
              ),
            ),
            Expanded(child: _page),
          ],
        ),
      ),
    );
  }

  /// Phones: the logo in the bar and a drawer with the same menu.
  Widget _narrowLayout() {
    final base = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.8),
        title: const BrandLogo(height: 36),
        actions: [IconButton(onPressed: _logout, icon: const Icon(Icons.logout), tooltip: 'Log out')],
      ),
      drawer: Theme(
        data: base.copyWith(
          navigationDrawerTheme: NavigationDrawerThemeData(
            backgroundColor: Colors.white,
            indicatorColor: AppColors.navyLight,
            indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            iconTheme: WidgetStateProperty.resolveWith(
              (s) => IconThemeData(color: s.contains(WidgetState.selected) ? AppColors.navy : AppColors.muted),
            ),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (s) => TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 15,
                fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
                color: s.contains(WidgetState.selected) ? AppColors.navy : AppColors.ink,
              ),
            ),
          ),
        ),
        child: NavigationDrawer(
          selectedIndex: _index,
          onDestinationSelected: (i) {
            setState(() => _index = i);
            Navigator.of(context).pop(); // close the drawer after choosing a section
          },
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(28, 28, 28, 4),
              child: Align(alignment: Alignment.centerLeft, child: BrandLogo(height: 56)),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(28, 0, 28, 16),
              child: Text('Admin', style: TextStyle(fontSize: 13, color: AppColors.muted, letterSpacing: 1.2)),
            ),
            for (final s in _sections) NavigationDrawerDestination(icon: Icon(s.icon), label: Text(s.label)),
          ],
        ),
      ),
      body: _page,
    );
  }
}

/// One row of the side panel: a navy-tinted pill when selected.
class _NavItem extends StatelessWidget {
  final _Section section;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({required this.section, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.navy : AppColors.ink;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? AppColors.navyLight : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            hoverColor: AppColors.navy.withValues(alpha: 0.06),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Icon(section.icon, size: 22, color: selected ? AppColors.navy : AppColors.muted),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      section.label,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
