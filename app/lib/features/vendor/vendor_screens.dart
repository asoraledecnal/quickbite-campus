import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repository.dart';
import '../../domain/models.dart';
import '../../domain/order_rules.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';

/// Vendor side: orders by pickup slot, dish counts, mark ready, sold-out toggle.
class VendorShell extends StatefulWidget {
  const VendorShell({super.key});

  @override
  State<VendorShell> createState() => _VendorShellState();
}

class _VendorShellState extends State<VendorShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final storeId = session.user?.storeId;
    if (storeId == null) return const Scaffold(body: Center(child: Text('Not a vendor account.')));

    return Scaffold(
      body: _tab == 0 ? VendorOrdersView(storeId: storeId) : VendorStockView(storeId: storeId),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.restaurant_menu_outlined), selectedIcon: Icon(Icons.restaurant_menu), label: 'Menu & stock'),
        ],
      ),
    );
  }
}

class VendorOrdersView extends StatelessWidget {
  const VendorOrdersView({super.key, required this.storeId});
  final String storeId;

  Future<void> _confirmPickup(BuildContext context, Order order) async {
    final ctrl = TextEditingController();
    final repo = context.read<QuickBiteRepository>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Confirm pickup'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Type the code the customer shows you. QR scanning comes in a later build.', style: AppText.body.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 12),
          TextField(
            key: const Key('pickupCode'),
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'QB-0000'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Back')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final done = repo.confirmPickup(order.id, ctrl.text);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(done ? '${order.code} handed over.' : 'Code does not match ${order.code}. Check it and try again.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<QuickBiteRepository>();
    final session = context.read<Session>();
    final store = repo.store(storeId)!;
    final orders = repo.ordersForStore(storeId);
    final active = orders.where((o) => o.isActive).toList();
    final toPrepare = active.where((o) => o.status != OrderStatus.ready).length;
    final ready = active.where((o) => o.status == OrderStatus.ready).length;

    // Group active orders by slot, in time order.
    final bySlot = <PickupSlot, List<Order>>{};
    for (final o in active) {
      final s = repo.slot(o.slotId);
      if (s != null) bySlot.putIfAbsent(s, () => []).add(o);
    }
    final slots = bySlot.keys.toList()..sort((a, b) => a.start.compareTo(b.start));

    return Column(children: [
      Container(
        color: AppColors.navy,
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 10, 8, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Vendor · ${store.location}', style: AppText.caption.copyWith(color: Colors.white70)),
                Text(store.name, style: AppText.bodyLg.copyWith(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 17)),
              ]),
            ),
            IconButton(
              tooltip: 'Sign out',
              color: Colors.white,
              icon: const Icon(Icons.logout),
              onPressed: () {
                session.signOut();
                context.go('/login');
              },
            ),
          ]),
          Row(children: [
            Text(store.isOpen ? 'Accepting orders' : 'Paused — not taking orders',
                style: AppText.caption.copyWith(color: store.isOpen ? const Color(0xFF8FD6A8) : Colors.white70)),
            const Spacer(),
            Switch(
              value: store.isOpen,
              activeTrackColor: AppColors.success,
              onChanged: (v) => repo.setStoreOpen(storeId, v),
            ),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            _stat('${orders.where((o) => o.status != OrderStatus.cancelled).length}', 'Orders today'),
            const SizedBox(width: 8),
            _stat('$toPrepare', 'To prepare'),
            const SizedBox(width: 8),
            _stat('$ready', 'Ready'),
          ]),
        ]),
      ),
      Expanded(
        child: active.isEmpty
            ? Center(child: Text('No open orders right now.', style: AppText.body.copyWith(color: AppColors.textMuted)))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  for (final s in slots) ...[
                    SectionTitle(slotRange(s.start, s.end), trailing: '${s.bookedCount} / ${s.capacity} booked'),
                    _CookList(orders: bySlot[s]!),
                    const SizedBox(height: 8),
                    for (final o in bySlot[s]!) _VendorOrderCard(order: o, onPickup: () => _confirmPickup(context, o)),
                  ],
                ],
              ),
      ),
    ]);
  }

  Widget _stat(String n, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .08), borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n, style: AppText.h2.copyWith(color: Colors.white)),
            Text(label, style: AppText.caption.copyWith(color: Colors.white70)),
          ]),
        ),
      );
}

/// "To cook" counts per dish for orders not yet ready.
class _CookList extends StatelessWidget {
  const _CookList({required this.orders});
  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    final counts = <String, int>{};
    for (final o in orders.where((o) => o.status == OrderStatus.placed || o.status == OrderStatus.preparing)) {
      for (final i in o.items) {
        counts[i.name] = (counts[i.name] ?? 0) + i.quantity;
      }
    }
    if (counts.isEmpty) return const SizedBox.shrink();
    final sorted = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return AppCard(
      color: AppColors.warningSoft,
      borderColor: AppColors.warningSoft,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('To cook', style: AppText.caption.copyWith(color: AppColors.warning, fontWeight: FontWeight.w700)),
        for (final e in sorted)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Expanded(child: Text(e.key, style: AppText.body)),
              Text('×${e.value}', style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
            ]),
          ),
      ]),
    );
  }
}

class _VendorOrderCard extends StatelessWidget {
  const _VendorOrderCard({required this.order, required this.onPickup});
  final Order order;
  final VoidCallback onPickup;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<QuickBiteRepository>();
    void advance() {
      try {
        repo.advanceOrder(order.id);
      } on OrderRuleException catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }

    final first = order.customerName.split(' ');
    final shortName = first.length > 1 ? '${first.first} ${first.last[0]}.' : order.customerName;

    final action = switch (order.status) {
      OrderStatus.placed => FilledButton(key: Key('start-${order.code}'), onPressed: advance, child: const Text('Start preparing')),
      OrderStatus.preparing => FilledButton(key: Key('ready-${order.code}'), onPressed: advance, child: const Text('Mark ready')),
      OrderStatus.ready => OutlinedButton.icon(
          key: Key('handover-${order.code}'),
          onPressed: onPickup,
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Confirm pickup'),
        ),
      _ => null,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(order.code, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
            Expanded(
              child: Text(' · $shortName · ${order.customerRole.label}',
                  overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
            ),
            StatusBadge.forOrder(order.status),
          ]),
          const SizedBox(height: 4),
          Text(itemsSummary(order.items), style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
          if (action != null) ...[
            const SizedBox(height: 10),
            SizedBox(height: 44, child: Theme(
              data: Theme.of(context).copyWith(
                filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44), textStyle: AppText.body.copyWith(fontWeight: FontWeight.w600))),
                outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44), textStyle: AppText.body.copyWith(fontWeight: FontWeight.w600))),
              ),
              child: action,
            )),
          ],
        ]),
      ),
    );
  }
}

class VendorStockView extends StatelessWidget {
  const VendorStockView({super.key, required this.storeId});
  final String storeId;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<QuickBiteRepository>();
    final menu = repo.menuFor(storeId);
    return Scaffold(
      appBar: AppBar(title: const Text('Menu & stock'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          const Notice(icon: Icons.touch_app_outlined, child: Text('Turn a dish off when it runs out. Customers see "Sold out" right away.')),
          for (final m in menu)
            Container(
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
              child: SwitchListTile(
                key: Key('stock-${m.id}'),
                contentPadding: EdgeInsets.zero,
                title: Text(m.name, style: AppText.body.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
                subtitle: Text(
                  '${peso(m.price, whole: true)} · ${m.isSoldOut ? 'Sold out — hidden from orders' : m.remaining != null ? '${m.remaining} left today' : 'Available'}',
                  style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400),
                ),
                value: m.isAvailable,
                activeTrackColor: AppColors.success,
                onChanged: (v) => repo.setItemAvailable(m.id, v),
              ),
            ),
        ],
      ),
    );
  }
}
