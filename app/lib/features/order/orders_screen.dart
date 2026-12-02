import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repository.dart';
import '../../domain/models.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';

/// "Orders" tab: the customer's active and past orders.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<QuickBiteRepository>();
    final user = context.watch<Session>().user;
    if (user == null) return const SizedBox.shrink(); // signing out
    final orders = repo.ordersForCustomer(user.id);
    final active = orders.where((o) => o.isActive).toList();
    final past = orders.where((o) => !o.isActive).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('My orders'), automaticallyImplyLeading: false),
      body: orders.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.textMuted),
                  const SizedBox(height: 12),
                  const Text('No orders yet', style: AppText.h2),
                  const SizedBox(height: 6),
                  Text('Your orders and pickup codes show up here.', textAlign: TextAlign.center, style: AppText.body.copyWith(color: AppColors.textMuted)),
                ]),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                if (active.isNotEmpty) const SectionTitle('Active'),
                for (final o in active) _OrderTile(order: o, repo: repo),
                if (past.isNotEmpty) const SectionTitle('Past'),
                for (final o in past) _OrderTile(order: o, repo: repo),
              ],
            ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.repo});
  final Order order;
  final QuickBiteRepository repo;

  @override
  Widget build(BuildContext context) {
    final slot = repo.slot(order.slotId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: () => context.push('/orders/${order.id}'),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(order.code, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                Flexible(child: StatusBadge.forOrder(order.status, customer: true)),
              ]),
              const SizedBox(height: 4),
              Text('${repo.store(order.storeId)?.name ?? ''}${slot != null ? ' · ${slotRange(slot.start, slot.end)}' : ''}',
                  style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
              Text(itemsSummary(order.items), maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
            ]),
          ),
          Text(peso(order.total), style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ]),
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final user = session.user;
    if (user == null) return const SizedBox.shrink(); // signing out
    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primarySoft,
                child: Text(user.name[0], style: AppText.h2.copyWith(color: AppColors.primaryDark)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user.name, style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w600)),
                  Text(user.email, style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
                  const SizedBox(height: 4),
                  StatusBadge(user.role.label, kind: BadgeKind.prep),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          if (context.read<QuickBiteRepository>().isDemo)
            const Notice(
              icon: Icons.science_outlined,
              child: Text('Demo data. It resets when you close the app. To try the vendor side, sign out and tap the Vendor demo button.'),
            )
          else
            const Notice(
              icon: Icons.science_outlined,
              child: Text('Payments are a demo: no real money moves yet. Orders and stalls are live.'),
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('signOut'),
            onPressed: () {
              session.signOut();
              context.go('/login');
            },
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
