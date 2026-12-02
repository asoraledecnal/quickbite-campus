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

class OrderDetailsScreen extends StatelessWidget {
  const OrderDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<QuickBiteRepository>();
    final session = context.watch<Session>();

    if (session.cartIsEmpty) return const _EmptyOrder();

    final store = repo.store(session.cartStoreId!)!;
    final slots = repo.slotsFor(store.id);
    final soldOut = OrderRules.soldOutItems(session.cartItems, repo.menuItem);

    return Scaffold(
      appBar: AppBar(title: const Text('Your order')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text.rich(TextSpan(style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400), children: [
            const TextSpan(text: 'From '),
            TextSpan(text: store.name, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
            TextSpan(text: ' · ${store.location}'),
          ])),
          for (final (i, item) in session.cartItems.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
              child: Row(children: [
                IconTile(icon: iconForDish(item.name), photo: repo.menuItem(item.menuItemId)?.photo, size: 52, seed: i),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.name, style: AppText.body.copyWith(fontWeight: FontWeight.w500)),
                    Text(peso(item.lineTotal, whole: true), style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
                  ]),
                ),
                Builder(builder: (_) {
                  final m = repo.menuItem(item.menuItemId)!;
                  return QuantityStepper(
                    quantity: item.quantity,
                    onAdd: () => session.add(m),
                    onRemove: () => session.remove(item.menuItemId),
                    canAdd: m.remaining == null || item.quantity < m.remaining!,
                  );
                }),
              ]),
            ),
          if (soldOut.isNotEmpty) ...[
            const SizedBox(height: 12),
            Notice(error: true, icon: Icons.error_outline, child: Text('Sold out now: ${soldOut.join(', ')}. Remove it to continue.')),
          ],
          const SectionTitle('Pickup time', trailing: 'Today'),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Notice(
              key: const Key('slotFeeNotice'),
              icon: Icons.schedule_outlined,
              child: Text('Reserving a pickup time costs ${peso(kPickupSlotFee)} per order. '
                  'You get it back if you cancel before the stall starts cooking.'),
            ),
          ),
          if (slots.isEmpty)
            const Notice(child: Text('No pickup times left today for this stall.'))
          else
            GridView(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 60,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final s in slots)
                  SlotChip(slot: s, selected: session.selectedSlotId == s.id, onTap: () => session.selectSlot(s.id)),
              ],
            ),
          const SizedBox(height: 16),
          SummaryRow('Subtotal', peso(session.cartSubtotal)),
          SummaryRow('Pickup-slot fee', peso(kPickupSlotFee), hint: '(refunded if you cancel)'),
          const Divider(height: 16),
          SummaryRow('Total', peso(session.cartTotal), total: true),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(
          key: const Key('proceedToPay'),
          onPressed: () {
            try {
              session.checkCart();
              context.push('/pay');
            } on OrderRuleException catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
            }
          },
          child: Text('Proceed to pay · ${peso(session.cartTotal)}'),
        ),
      ),
    );
  }
}

class SlotChip extends StatelessWidget {
  const SlotChip({super.key, required this.slot, required this.selected, required this.onTap});
  final PickupSlot slot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final full = slot.isFull;
    final few = !full && slot.left <= 2;
    final bg = full ? AppColors.disabledSoft : selected ? AppColors.primarySoft : AppColors.surface;
    final border = full ? AppColors.disabledSoft : selected ? AppColors.primary : AppColors.border;
    final sub = full ? 'Full' : '${slot.left} left${selected ? ' · Selected' : ''}';
    final subColor = selected ? AppColors.primaryDark : few ? AppColors.warning : AppColors.textMuted;

    return Semantics(
      button: true,
      selected: selected,
      enabled: !full,
      label: '${slotRange(slot.start, slot.end)}, $sub',
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: border, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: full ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(
                '${clock(slot.start)} – ${clock(slot.end)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: full ? AppColors.textMuted : null,
                  decoration: full ? TextDecoration.lineThrough : null,
                ),
              ),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontSize: 11, color: subColor, fontWeight: few || selected ? FontWeight.w600 : FontWeight.w400)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _EmptyOrder extends StatelessWidget {
  const _EmptyOrder();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Your order')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const CircleAvatar(
                radius: 48,
                backgroundColor: AppColors.primarySoft,
                child: Icon(Icons.shopping_bag_outlined, size: 44, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              const Text('Your order is empty', style: AppText.h2),
              const SizedBox(height: 6),
              Text('Add dishes from a stall menu. You can pick your pickup time after.',
                  textAlign: TextAlign.center, style: AppText.body.copyWith(color: AppColors.textMuted)),
              const SizedBox(height: 24),
              SizedBox(width: 200, child: OutlinedButton(onPressed: () => context.go('/home'), child: const Text('Browse stalls'))),
            ]),
          ),
        ),
      );
}
