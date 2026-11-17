import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repository.dart';
import '../../domain/models.dart';
import '../../widgets/common.dart';

class OrderConfirmedScreen extends StatelessWidget {
  const OrderConfirmedScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<QuickBiteRepository>();
    final order = repo.order(orderId);
    if (order == null) return const Scaffold(body: Center(child: Text('Order not found.')));
    final store = repo.store(order.storeId)!;
    final slot = repo.slot(order.slotId)!;
    final cancelled = order.status == OrderStatus.cancelled;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          children: [
            // BUG-004: coming back here later (e.g. with Back) shows the real
            // status instead of a stale "confirmed".
            Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: cancelled ? AppColors.disabledSoft : AppColors.success,
                child: Icon(cancelled ? Icons.block : Icons.check, size: 44, color: cancelled ? AppColors.disabled : Colors.white),
              ),
            ),
            const SizedBox(height: 12),
            Text(cancelled ? 'Order cancelled' : 'Order confirmed!', textAlign: TextAlign.center, style: AppText.h1),
            Text(cancelled ? 'This order was cancelled and refunded.' : 'Show this code at the stall when you pick up.',
                textAlign: TextAlign.center, style: AppText.body.copyWith(color: AppColors.textMuted)),
            const SizedBox(height: 18),
            PickupCodeCard(code: order.code, rows: [
              ('Stall', store.name),
              ('Pickup', slotRange(slot.start, slot.end)),
              ('Paid', '${peso(order.total)} · ${order.payment?.method.label ?? ''}'),
            ]),
          ],
        ),
      ),
      bottomNavigationBar: BottomBar(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          FilledButton(key: const Key('track'), onPressed: () => context.go('/orders/${order.id}'), child: Text(cancelled ? 'View order' : 'Track my order')),
          TextButton(onPressed: () => context.go('/home'), child: const Text('Back to home')),
        ]),
      ),
    );
  }
}

class PickupCodeCard extends StatelessWidget {
  const PickupCodeCard({super.key, required this.code, this.rows = const []});
  final String code;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(children: [
          Semantics(
            label: 'Pickup QR code for $code',
            child: QrImageView(
              data: code,
              size: 168,
              padding: EdgeInsets.zero,
              eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.text),
              dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.text),
            ),
          ),
          const SizedBox(height: 12),
          Text('Order code', style: AppText.caption.copyWith(color: AppColors.textMuted)),
          SelectableText(code, style: AppText.display),
          if (rows.isNotEmpty) ...[
            const Divider(height: 28),
            for (final (k, v) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Text(k, style: AppText.body.copyWith(color: AppColors.textMuted)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(v, textAlign: TextAlign.right, style: AppText.body.copyWith(fontWeight: FontWeight.w600))),
                ]),
              ),
          ],
        ]),
      );
}
