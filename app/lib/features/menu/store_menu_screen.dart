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

class StoreMenuScreen extends StatefulWidget {
  const StoreMenuScreen({super.key, required this.storeId});
  final String storeId;

  @override
  State<StoreMenuScreen> createState() => _StoreMenuScreenState();
}

class _StoreMenuScreenState extends State<StoreMenuScreen> {
  String _category = 'All';

  Future<void> _add(Session session, MenuItem item) async {
    if (session.wouldReplaceCart(item.storeId)) {
      final other = context.read<QuickBiteRepository>().store(session.cartStoreId!)!.name;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Start a new order?'),
          content: Text('Your order from $other will be cleared. One order is for one stall.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep it')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Start new')),
          ],
        ),
      );
      if (ok != true) return;
    }
    session.add(item);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<QuickBiteRepository>();
    final session = context.watch<Session>();
    final store = repo.store(widget.storeId);
    if (store == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Stall not found.')));
    }
    final menu = repo.menuFor(store.id);
    final categories = ['All', ...{for (final m in menu) m.category}];
    final shown = _category == 'All' ? menu : menu.where((m) => m.category == _category).toList();
    final slots = repo.slotsFor(store.id).where((s) => !s.isFull);
    final cartHere = session.cartStoreId == store.id && !session.cartIsEmpty;
    final canOrder = store.isOpenAt(repo.now());

    return Scaffold(
      appBar: AppBar(title: Text(store.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          AppCard(
            child: Row(children: [
              IconTile(icon: iconForStore(store.icon), photo: store.photo, size: 56, seed: int.tryParse(store.id.substring(1)) ?? 0),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(store.location, style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
                  Text(
                    canOrder
                        ? 'Open until ${minutesToTime(store.closesAt)}${slots.isNotEmpty ? ' · Next pickup ${clock(slots.first.start)} ${amPm(slots.first.start)}' : ''}'
                        : store.isOpen
                            ? 'Closed now. Open ${minutesToTime(store.opensAt)} – ${minutesToTime(store.closesAt)}.'
                            : 'Not taking orders right now.',
                    style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400),
                  ),
                ]),
              ),
            ]),
          ),
          if (!canOrder) ...[
            const SizedBox(height: 12),
            const Notice(icon: Icons.do_not_disturb_on_outlined, child: Text('This stall is closed, so you can look at the menu but not order.')),
          ],
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final c in categories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: AppChoiceChip(label: c, selected: _category == c, onSelected: () => setState(() => _category = c)),
                ),
            ]),
          ),
          const SizedBox(height: 4),
          for (final (i, m) in shown.indexed)
            MenuItemRow(
              item: m,
              seed: i,
              quantity: session.quantityOf(m.id),
              canOrder: canOrder,
              onAdd: () => _add(session, m),
              onRemove: () => session.remove(m.id),
            ),
        ],
      ),
      bottomNavigationBar: cartHere
          ? BottomBar(
              child: Material(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  key: const Key('viewOrder'),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: () => context.push('/order'),
                  child: SizedBox(
                    height: 56,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(children: [
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: Colors.white,
                          child: Text('${session.cartCount}', style: AppText.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text('View order', style: AppText.bodyLg.copyWith(color: Colors.white, fontWeight: FontWeight.w600))),
                        Text(peso(session.cartSubtotal, whole: true), style: AppText.bodyLg.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class MenuItemRow extends StatelessWidget {
  const MenuItemRow({
    super.key,
    required this.item,
    required this.seed,
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
    this.canOrder = true,
  });

  final MenuItem item;
  final int seed;
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final bool canOrder;

  @override
  Widget build(BuildContext context) {
    final sold = item.isSoldOut;
    final atLimit = item.remaining != null && quantity >= item.remaining!;
    final badge = sold
        ? const StatusBadge('Sold out', kind: BadgeKind.out, icon: Icons.block)
        : item.isFewLeft
            ? StatusBadge('${item.remaining} left', kind: BadgeKind.warn, icon: Icons.warning_amber_rounded)
            : canOrder
                ? const StatusBadge('Available', kind: BadgeKind.ok, icon: Icons.check_circle_outline)
                : null;

    Widget? action;
    if (!sold && canOrder) {
      action = quantity > 0
          ? QuantityStepper(quantity: quantity, onAdd: onAdd, onRemove: onRemove, canAdd: !atLimit)
          : IconButton.filled(
              key: Key('add-${item.id}'),
              tooltip: 'Add ${item.name}',
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, fixedSize: const Size(40, 40)),
            );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
      child: Row(children: [
        IconTile(icon: iconForDish(item.name), photo: item.photo, seed: seed, dimmed: sold),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name, style: AppText.body.copyWith(fontSize: 15, fontWeight: FontWeight.w500, color: sold ? AppColors.textMuted : null)),
            const SizedBox(height: 2),
            Text(peso(item.price, whole: true), style: AppText.body.copyWith(fontWeight: FontWeight.w600, color: sold ? AppColors.textMuted : null)),
            if (badge != null) ...[const SizedBox(height: 4), badge],
          ]),
        ),
        ?action,
      ]),
    );
  }
}
