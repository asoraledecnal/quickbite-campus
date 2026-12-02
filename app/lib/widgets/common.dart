import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../domain/models.dart';

// ---------- Logo ----------

/// App mark from quickbite-icon.svg: orange gradient tile, white bag with
/// check, navy clock badge.
class QuickBiteLogo extends StatelessWidget {
  const QuickBiteLogo({super.key, this.size = 72, this.inverted = false});
  final double size;

  /// White tile with orange bag, for use on an orange header.
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              color: inverted ? Colors.white : null,
              gradient: inverted
                  ? null
                  : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.brandLight, AppColors.brand],
                    ),
              borderRadius: BorderRadius.circular(size * .22),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.shopping_bag, color: inverted ? AppColors.brand : Colors.white, size: size * .58),
          ),
          Positioned(
            right: -size * .06,
            top: -size * .06,
            child: Container(
              width: size * .3,
              height: size * .3,
              decoration: BoxDecoration(
                color: AppColors.navy,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cream, width: size * .03),
              ),
              child: Icon(Icons.schedule, size: size * .2, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Badges ----------

enum BadgeKind { ok, warn, out, ready, prep, closed, newOrder }

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, required this.kind, this.icon});
  final String label;
  final BadgeKind kind;
  final IconData? icon;

  /// [customer] true shows customer wording ("Order placed") instead of the
  /// vendor's "New".
  factory StatusBadge.forOrder(OrderStatus s, {bool customer = false}) => switch (s) {
        OrderStatus.placed => customer
            ? const StatusBadge('Order placed', kind: BadgeKind.prep, icon: Icons.receipt_long_outlined)
            : const StatusBadge('New', kind: BadgeKind.newOrder, icon: Icons.fiber_new_outlined),
        OrderStatus.preparing => const StatusBadge('Preparing', kind: BadgeKind.prep, icon: Icons.soup_kitchen_outlined),
        OrderStatus.ready => const StatusBadge('Ready', kind: BadgeKind.ready, icon: Icons.check),
        OrderStatus.pickedUp => const StatusBadge('Picked up', kind: BadgeKind.closed, icon: Icons.done_all),
        OrderStatus.cancelled => const StatusBadge('Cancelled', kind: BadgeKind.closed, icon: Icons.block),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      BadgeKind.ok || BadgeKind.newOrder => (AppColors.successSoft, AppColors.success),
      BadgeKind.warn => (AppColors.warningSoft, AppColors.warning),
      BadgeKind.out || BadgeKind.closed => (AppColors.disabledSoft, AppColors.disabled),
      BadgeKind.ready => (AppColors.accent, AppColors.text),
      BadgeKind.prep => (AppColors.primarySoft, AppColors.primaryDark),
    };
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: fg))),
      ]),
    );
  }
}

// ---------- Icon tile ----------

IconData iconForDish(String name) {
  final n = name.toLowerCase();
  if (n.contains('talong') || n.contains('silog')) return Icons.egg_outlined;
  if (n.contains('sinigang') || n.contains('lomi')) return Icons.soup_kitchen_outlined;
  // Material has no drumstick icon: chicken dishes use a plated meal.
  if (n.contains('adobo') || n.contains('chicken')) return Icons.dinner_dining_outlined;
  if (n.contains('pancit')) return Icons.ramen_dining_outlined;
  if (n.contains('water') || n.contains('juice') || n.contains('tea')) return Icons.local_drink_outlined;
  if (n.contains('coffee')) return Icons.local_cafe_outlined;
  if (n.contains('sandwich')) return Icons.lunch_dining_outlined;
  if (n.contains('turon') || n.contains('banana')) return Icons.bakery_dining_outlined;
  return Icons.rice_bowl_outlined;
}

IconData iconForStore(StoreIcon i) => switch (i) {
      StoreIcon.riceBowl => Icons.rice_bowl_outlined,
      StoreIcon.egg => Icons.egg_alt_outlined,
      StoreIcon.cafe => Icons.local_cafe_outlined,
      StoreIcon.noodles => Icons.ramen_dining_outlined,
    };

/// Square tile with a photo (stall picture or food photo), or the icon when
/// there is no photo or it cannot load.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.photo, this.size = 64, this.seed = 0, this.dimmed = false});
  final IconData icon;
  final String? photo;
  final double size;
  final int seed;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final iconBox = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.tiles[seed.abs() % AppColors.tiles.length],
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(icon, color: AppColors.primaryDark, size: size * .45),
    );
    return Opacity(
      opacity: dimmed ? .4 : 1,
      child: photo == null
          ? iconBox
          : ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: SizedBox(width: size, height: size, child: photoImage(photo!, fallback: iconBox)),
            ),
    );
  }
}

/// A photo from a web URL (Supabase Storage, or a picked image on web) or a
/// file on the phone (demo data). Shows [fallback] if it cannot load.
Widget photoImage(String photo, {required Widget fallback, BoxFit fit = BoxFit.cover}) {
  Widget onError(BuildContext _, Object _, StackTrace? _) => fallback;
  if (kIsWeb || photo.startsWith('http') || photo.startsWith('blob:')) {
    return Image.network(photo, fit: fit, errorBuilder: onError);
  }
  return Image.file(File(photo), fit: fit, errorBuilder: onError);
}

// ---------- Choice chip ----------

/// Chip with explicit label colors (BUG-009: theme label colors were not
/// applied in Flutter 3.50, so labels came out white on white).
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({super.key, required this.label, required this.selected, required this.onSelected});
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: Text(
          label,
          style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: selected ? Colors.white : AppColors.text),
        ),
        selected: selected,
        onSelected: (_) => onSelected(),
        showCheckmark: false,
        color: WidgetStatePropertyAll(selected ? AppColors.text : AppColors.surface),
        side: BorderSide(color: selected ? AppColors.text : AppColors.border),
        shape: const StadiumBorder(),
      );
}

// ---------- Card ----------

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(AppSpace.md), this.onTap, this.color, this.borderColor});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Material(
        color: color ?? AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: borderColor ?? AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

// ---------- Quantity stepper ----------

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({super.key, required this.quantity, required this.onAdd, required this.onRemove, this.canAdd = true});
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final bool canAdd;

  @override
  Widget build(BuildContext context) => Container(
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _btn(quantity == 1 ? Icons.delete_outline : Icons.remove, onRemove, quantity == 1 ? 'Remove' : 'Less'),
          SizedBox(width: 22, child: Text('$quantity', textAlign: TextAlign.center, style: AppText.body.copyWith(fontWeight: FontWeight.w600))),
          _btn(Icons.add, canAdd ? onAdd : null, 'More'),
        ]),
      );

  Widget _btn(IconData i, VoidCallback? f, String tip) => IconButton(
        onPressed: f,
        icon: Icon(i, size: 18),
        color: AppColors.primary,
        tooltip: tip,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        padding: EdgeInsets.zero,
        // Visible 40, touch target stays 48 via materialTapTargetSize.
        style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.padded),
      );
}

// ---------- Notice ----------

class Notice extends StatelessWidget {
  const Notice({super.key, required this.child, this.icon = Icons.info_outline, this.error = false});
  final Widget child;
  final IconData icon;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final bg = error ? AppColors.primarySoft : AppColors.warningSoft;
    final fg = error ? AppColors.primaryDark : AppColors.warning;
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: fg),
        const SizedBox(width: 10),
        Expanded(child: DefaultTextStyle(style: AppText.caption.copyWith(color: fg, height: 1.4, fontWeight: FontWeight.w400), child: child)),
      ]),
    );
  }
}

class DemoTag extends StatelessWidget {
  const DemoTag({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.science_outlined, size: 14, color: AppColors.warning),
          const SizedBox(width: 4),
          Text('DEMO', style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.warning, letterSpacing: .3)),
        ]),
      );
}

// ---------- Rows ----------

class SummaryRow extends StatelessWidget {
  const SummaryRow(this.label, this.value, {super.key, this.total = false, this.valueColor, this.hint});
  final String label;
  final String value;
  final bool total;
  final Color? valueColor;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final style = total ? AppText.h2.copyWith(fontSize: 18, fontWeight: FontWeight.w700) : AppText.body;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Text.rich(TextSpan(children: [
            TextSpan(text: label, style: total ? style : style.copyWith(color: AppColors.textMuted)),
            if (hint != null) TextSpan(text: ' $hint', style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
          ])),
        ),
        Text(value, style: style.copyWith(color: valueColor, fontWeight: total ? FontWeight.w700 : FontWeight.w500)),
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Row(children: [
          Expanded(child: Text(title, style: AppText.body.copyWith(fontWeight: FontWeight.w600))),
          if (trailing != null) Text(trailing!, style: AppText.caption.copyWith(color: AppColors.textMuted)),
        ]),
      );
}

/// Sticky bottom area with a top border.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [BoxShadow(color: Color(0x141F1A1A), blurRadius: 8, offset: Offset(0, -2))],
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: SafeArea(top: false, child: child),
      );
}

String itemsSummary(List<OrderItem> items) => items.map((i) => '${i.quantity} × ${i.name}').join(' · ');

String pesoWhole(int c) => peso(c, whole: true);
