import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/motion.dart';
import '../../models/profile.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/catalog_repository.dart';
import '../../repositories/customer_repository.dart';
import 'cubit/calendar_cubit.dart';
import 'cubit/home_cubit.dart';
import 'cubit/plans_cubit.dart';
import 'cubit/profile_cubit.dart';
import 'cubit/wallet_cubit.dart';
import 'view/calendar_page.dart';
import 'view/home_page.dart';
import 'view/profile_page.dart';
import 'view/shop_page.dart';
import 'view/wallet_page.dart';

/// The consumer app: five tabs, each with its own Cubit watching live data.
class ConsumerShell extends StatefulWidget {
  final Profile profile;
  const ConsumerShell({super.key, required this.profile});

  @override
  State<ConsumerShell> createState() => _ConsumerShellState();
}

class _ConsumerShellState extends State<ConsumerShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final phone = widget.profile.phone;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (c) => HomeCubit(auth: c.read<AuthRepository>(), customer: c.read<CustomerRepository>(), catalog: c.read<CatalogRepository>(), phone: phone),
        ),
        BlocProvider(
          create: (c) => PlansCubit(auth: c.read<AuthRepository>(), customer: c.read<CustomerRepository>(), catalog: c.read<CatalogRepository>(), phone: phone),
        ),
        BlocProvider(
          create: (c) => WalletCubit(auth: c.read<AuthRepository>(), customer: c.read<CustomerRepository>(), catalog: c.read<CatalogRepository>(), phone: phone),
        ),
        BlocProvider(
          create: (c) => CalendarCubit(customer: c.read<CustomerRepository>(), catalog: c.read<CatalogRepository>(), phone: phone),
        ),
        BlocProvider(
          create: (c) => ProfileCubit(auth: c.read<AuthRepository>(), customer: c.read<CustomerRepository>(), initial: widget.profile),
        ),
      ],
      child: Scaffold(
        body: FadeIndexedStack(
          index: _tab,
          children: [
            HomePage(onOpenWallet: () => setState(() => _tab = 2)),
            const CalendarPage(),
            const WalletPage(),
            const ShopPage(),
            const ProfilePage(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Orders'),
            NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'Wallet'),
            NavigationDestination(icon: Icon(Icons.shopping_bag_outlined), selectedIcon: Icon(Icons.shopping_bag), label: 'Shop'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
          ],
        ),
      ),
    );
  }
}
