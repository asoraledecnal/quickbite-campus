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
import 'order_confirmed_screen.dart';

class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, required this.orderId});
  final String orderId;

  String _t(DateTime? t) => t == null ? '' : '${clock(t)} ${amPm(t)}';

  Future<void> _cancel(BuildContext context, Order order) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: Text('You get ${peso(OrderRules.refundOnCancel(order))} back, including the pickup-slot fee.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep order')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cancel order')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      context.read<QuickBiteRepository>().cancelOrder(order.id, context.read<Session>().user!);
    } on OrderRuleException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _gotFood(BuildContext context, Order order) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Got your food?'),
        content: const Text('Tap Yes once the stall has handed you your order. This finishes the order.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Not yet')),
          TextButton(key: const Key('gotFoodConfirm'), onPressed: () => Navigator.pop(c, true), child: const Text('Yes, I got it')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      context.read<QuickBiteRepository>().markPickedUp(order.id, byVendor: false);
    } on OrderRuleException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _showCode(BuildContext context, Order order) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          child: PickupCodeCard(code: order.code),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<QuickBiteRepository>();
    final order = repo.order(orderId);
    if (order == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Order not found.')));
    final store = repo.store(order.storeId)!;
    final slot = repo.slot(order.slotId)!;
    final s = order.status;

    final (Color bannerBg, IconData bannerIcon, String bannerTitle, String bannerText) = switch (s) {
      OrderStatus.placed => (AppColors.primarySoft, Icons.receipt_long_outlined, 'Order received',
          '${store.name} has your order. You can still cancel until they start cooking.'),
      OrderStatus.preparing => (AppColors.primarySoft, Icons.soup_kitchen_outlined, 'Preparing your food',
          'Be at ${store.name} between ${slotRange(slot.start, slot.end)}.'),
      OrderStatus.ready => (AppColors.accent, Icons.notifications_active, 'Ready for pickup',
          'Go to ${store.name}, ${store.location}. Show code ${order.code}, then tap "I got my food".'),
      OrderStatus.pickedUp => (AppColors.successSoft, Icons.done_all, 'Picked up', 'Enjoy your meal!'),
      OrderStatus.cancelled => (AppColors.disabledSoft, Icons.block, 'Cancelled',
          '${peso(OrderRules.refundOnCancel(order))} refunded to ${order.payment?.method.label ?? 'your wallet'} (demo).'),
    };

    final steps = [
      (OrderStatus.placed, Icons.receipt_long_outlined, 'Order placed',
          '${_t(order.history[OrderStatus.placed])} · Paid with ${order.payment?.method.label ?? '—'}'),
      (OrderStatus.preparing, Icons.soup_kitchen_outlined, 'Preparing', _t(order.history[OrderStatus.preparing])),
      (OrderStatus.ready, Icons.shopping_bag_outlined, 'Ready for pickup',
          '${_t(order.history[OrderStatus.ready])}${order.history[OrderStatus.ready] != null ? ' · ' : ''}Pickup ${slotRange(slot.start, slot.end)}'),
      (OrderStatus.pickedUp, Icons.done_all, 'Picked up',
          order.history[OrderStatus.pickedUp] != null ? _t(order.history[OrderStatus.pickedUp]) : 'Tap "I got my food" or the stall marks it'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Order ${order.code}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          AppCard(
            color: bannerBg,
            borderColor: bannerBg,
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(bannerIcon, color: AppColors.text),
                const SizedBox(width: 10),
                Expanded(child: Text(bannerTitle, key: const Key('statusTitle'), style: AppText.h2)),
              ]),
              const SizedBox(height: 4),
              Text(bannerText, style: AppText.body),
            ]),
          ),
          if (s != OrderStatus.cancelled) ...[
            const SectionTitle('Status'),
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(children: [
                for (final (i, (st, icon, title, sub)) in steps.indexed)
                  _Step(
                    icon: icon,
                    title: title,
                    sub: sub,
                    state: s == OrderStatus.pickedUp || st.index < s.index
                        ? _StepState.done
                        : st == s
                            ? _StepState.now
                            : _StepState.next,
                    last: i == steps.length - 1,
                  ),
              ]),
            ),
          ],
          const SectionTitle('Items'),
          AppCard(
            child: Column(children: [
              for (final it in order.items) SummaryRow('${it.quantity} × ${it.name}', peso(it.lineTotal, whole: true)),
              const Divider(height: 16),
              SummaryRow('Pickup-slot fee', peso(order.slotFee)),
              SummaryRow('Total', peso(order.total), total: true),
            ]),
          ),
          if (OrderRules.customerCanCancel(order)) ...[
            const SizedBox(height: 8),
            TextButton(key: const Key('cancelOrder'), onPressed: () => _cancel(context, order), child: const Text('Cancel order')),
          ],
        ],
      ),
      bottomNavigationBar: order.isActive
          ? BottomBar(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (s == OrderStatus.ready) ...[
                  FilledButton.icon(
                    key: const Key('gotFood'),
                    onPressed: () => _gotFood(context, order),
                    icon: const Icon(Icons.done_all),
                    label: const Text('I got my food'),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: () => _showCode(context, order),
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('Show pickup code'),
                ),
              ]),
            )
          : null,
    );
  }
}

enum _StepState { done, now, next }

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.title, required this.sub, required this.state, required this.last});
  final IconData icon;
  final String title;
  final String sub;
  final _StepState state;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (state) {
      _StepState.done => (AppColors.success, Colors.white),
      _StepState.now => (AppColors.accent, AppColors.text),
      _StepState.next => (AppColors.disabledSoft, AppColors.textMuted),
    };
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Column(children: [
          CircleAvatar(radius: 18, backgroundColor: bg, child: Icon(state == _StepState.done ? Icons.check : icon, size: 20, color: fg)),
          if (!last) Expanded(child: Container(width: 2, color: AppColors.border)),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.body.copyWith(fontWeight: FontWeight.w600, color: state == _StepState.next ? AppColors.textMuted : null)),
              if (sub.isNotEmpty) Text(sub, style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
            ]),
          ),
        ),
      ]),
    );
  }
}
