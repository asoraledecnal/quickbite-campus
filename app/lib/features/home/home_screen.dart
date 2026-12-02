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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = '';

  String _greeting(DateTime now) {
    final h = now.hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<QuickBiteRepository>();
    final session = context.watch<Session>();
    final q = _query.toLowerCase();
    final stores = repo.stores.where((s) {
      if (!s.approved) return false; // new stalls wait for the QuickBite team
      if (q.isEmpty) return true;
      return s.name.toLowerCase().contains(q) || repo.menuFor(s.id).any((m) => m.name.toLowerCase().contains(q));
    }).toList()
      // Open stalls first, then by name.
      ..sort((a, b) {
        final now = repo.now();
        final open = (b.isOpenAt(now) ? 1 : 0) - (a.isOpenAt(now) ? 1 : 0);
        return open != 0 ? open : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    return Scaffold(
      body: Column(children: [
        Container(
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 12, 16, 20),
          child: Column(children: [
            Row(children: [
              const QuickBiteLogo(size: 36, inverted: true),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${_greeting(repo.now())}, ${session.user?.firstName ?? ''}',
                      style: AppText.caption.copyWith(color: Colors.white.withValues(alpha: .85))),
                  Text('What are you eating today?', style: AppText.bodyLg.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search stalls or dishes',
                border: OutlineInputBorder(borderSide: BorderSide.none, borderRadius: BorderRadius.all(Radius.circular(12))),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide.none, borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
            ),
          ]),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            children: [
              if (_query.isEmpty)
                const Notice(
                  icon: Icons.schedule,
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: 'Order before your break. ', style: TextStyle(fontWeight: FontWeight.w600)),
                    TextSpan(text: 'Pick a pickup time and your food is ready when you get there.'),
                  ])),
                ),
              SectionTitle(_query.isEmpty ? 'All stalls' : 'Results', trailing: '${stores.length} ${stores.length == 1 ? 'stall' : 'stalls'} · Main canteen'),
              if (stores.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text('No stall or dish matches "$_query".', textAlign: TextAlign.center, style: AppText.body.copyWith(color: AppColors.textMuted)),
                ),
              for (final (i, s) in stores.indexed) ...[
                StoreCard(store: s, now: repo.now(), seed: i, dishCount: repo.menuFor(s.id).length, busy: _isBusy(repo, s)),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ]),
    );
  }

  /// Busy when the next open slot is at least 75% booked.
  bool _isBusy(QuickBiteRepository repo, Store s) {
    final slots = repo.slotsFor(s.id).where((x) => !x.isFull);
    if (slots.isEmpty) return false;
    final next = slots.first;
    return next.bookedCount / next.capacity >= .75;
  }
}

class StoreCard extends StatelessWidget {
  const StoreCard({super.key, required this.store, required this.now, required this.seed, required this.dishCount, this.busy = false});
  final Store store;
  final DateTime now;
  final int seed;
  final int dishCount;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final closed = !store.isOpenAt(now);
    final paused = !store.isOpen;
    return AppCard(
      onTap: () => context.push('/store/${store.id}'),
      child: Row(children: [
        IconTile(icon: iconForStore(store.icon), photo: store.photo, size: 72, seed: seed, dimmed: closed),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(store.name, style: AppText.bodyLg.copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: closed ? AppColors.textMuted : null)),
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  '${store.location} · ${closed ? 'Hours ${minutesToTime(store.opensAt)} – ${minutesToTime(store.closesAt)}' : 'Open until ${minutesToTime(store.closesAt)}'}',
                  style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400),
                ),
              ),
            ]),
            const SizedBox(height: 6),
            if (closed)
              StatusBadge(paused ? 'Not taking orders' : 'Closed now', kind: BadgeKind.closed, icon: Icons.do_not_disturb_on_outlined)
            else if (busy)
              const StatusBadge('Busy · book a later slot', kind: BadgeKind.warn, icon: Icons.hourglass_bottom)
            else
              StatusBadge('Open · $dishCount dishes', kind: BadgeKind.ok, icon: Icons.check_circle_outline),
          ]),
        ),
        const Icon(Icons.chevron_right, color: AppColors.textMuted),
      ]),
    );
  }
}
