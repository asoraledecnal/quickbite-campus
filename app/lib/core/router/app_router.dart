import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/menu/store_menu_screen.dart';
import '../../features/order/order_confirmed_screen.dart';
import '../../features/order/order_details_screen.dart';
import '../../features/order/order_tracking_screen.dart';
import '../../features/order/orders_screen.dart';
import '../../features/payment/payment_screen.dart';
import '../../features/vendor/vendor_screens.dart';
import '../../state/session.dart';
import '../format.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

const _publicRoutes = {'/login', '/signup'};

GoRouter buildRouter(Session session) => GoRouter(
      initialLocation: '/login',
      refreshListenable: session,
      redirect: (context, state) {
        final loc = state.matchedLocation;
        final user = session.user;
        if (user == null) return _publicRoutes.contains(loc) ? null : '/login';
        if (_publicRoutes.contains(loc)) return user.isVendor ? '/vendor' : '/home';
        if (user.isVendor && !loc.startsWith('/vendor')) return '/vendor';
        if (!user.isVendor && loc.startsWith('/vendor')) return '/home';
        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
        GoRoute(path: '/signup', builder: (_, _) => const SignUpScreen()),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => _CustomerShell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/orders',
                builder: (_, _) => const OrdersScreen(),
                // BUG-004: tracking lives inside the Orders tab, so it always
                // has a back arrow (to My orders) and the bottom navigation.
                routes: [GoRoute(path: ':id', builder: (_, s) => OrderTrackingScreen(orderId: s.pathParameters['id']!))],
              ),
            ]),
            StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())]),
          ],
        ),
        GoRoute(path: '/store/:id', builder: (_, s) => StoreMenuScreen(storeId: s.pathParameters['id']!)),
        GoRoute(path: '/order', builder: (_, _) => const OrderDetailsScreen()),
        GoRoute(path: '/pay', builder: (_, _) => const PaymentScreen()),
        GoRoute(path: '/confirmed/:id', builder: (_, s) => OrderConfirmedScreen(orderId: s.pathParameters['id']!)),
        GoRoute(path: '/vendor', builder: (_, _) => const VendorShell()),
      ],
    );

class _CustomerShell extends StatelessWidget {
  const _CustomerShell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    return Scaffold(
      body: shell,
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        // BUG-005: the open order is reachable from every tab.
        if (!session.cartIsEmpty) const _CartStrip(),
        NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Orders'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ]),
    );
  }
}

class _CartStrip extends StatelessWidget {
  const _CartStrip();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final n = session.cartCount;
    return Material(
      color: AppColors.primary,
      child: InkWell(
        key: const Key('cartStrip'),
        onTap: () => context.push('/order'),
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Your order · $n ${n == 1 ? 'item' : 'items'}',
                    style: AppText.body.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
              Text(peso(session.cartSubtotal, whole: true),
                  style: AppText.body.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
              const Icon(Icons.chevron_right, color: Colors.white),
            ]),
          ),
        ),
      ),
    );
  }
}
