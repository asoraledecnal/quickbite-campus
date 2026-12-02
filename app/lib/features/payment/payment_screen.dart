import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/payment_gateway.dart';
import '../../data/repository.dart';
import '../../domain/models.dart';
import '../../domain/order_rules.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';

/// Mock GCash / Maya payment. DEMO ONLY — see .claude/skills/payment-mock.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  PaymentMethod _method = PaymentMethod.gcash;
  bool _paying = false;
  String? _error;

  Future<void> _pay() async {
    final session = context.read<Session>();
    setState(() {
      _paying = true;
      _error = null;
    });
    try {
      final order = await session.payAndPlace(_method);
      if (!mounted) return;
      context.go('/confirmed/${order.id}');
    } on OrderRuleException catch (e) {
      if (!mounted) return;
      setState(() {
        _paying = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final repo = context.watch<QuickBiteRepository>();
    final mock = context.read<PaymentGateway>();

    if (session.cartIsEmpty && !_paying) {
      return Scaffold(appBar: AppBar(title: const Text('Payment')), body: const Center(child: Text('Nothing to pay for.')));
    }
    if (_error != null) return _failed(session);

    final store = session.cartStoreId == null ? null : repo.store(session.cartStoreId!);
    final slot = session.selectedSlotId == null ? null : repo.slot(session.selectedSlotId!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
        actions: const [Padding(padding: EdgeInsets.only(right: 12), child: DemoTag())],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text('Amount to pay', style: AppText.caption.copyWith(color: AppColors.textMuted)),
              Text(peso(session.cartTotal), style: AppText.display.copyWith(letterSpacing: 0)),
              Text('Food ${peso(session.cartSubtotal)} + pickup-slot fee ${peso(kPickupSlotFee)}',
                  key: const Key('payBreakdown'),
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
              if (store != null && slot != null)
                Text('${store.name} · Pickup ${slotRange(slot.start, slot.end)}',
                    textAlign: TextAlign.center, style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
            ]),
          ),
          const SectionTitle('Pay with'),
          _MethodTile(
            label: 'GCash',
            sub: 'Demo wallet',
            badge: 'G',
            color: const Color(0xFF1F5FD1),
            selected: _method == PaymentMethod.gcash,
            onTap: _paying ? null : () => setState(() => _method = PaymentMethod.gcash),
          ),
          const SizedBox(height: 10),
          _MethodTile(
            label: 'Maya',
            sub: 'Demo wallet',
            badge: 'M',
            color: const Color(0xFF17A34A),
            selected: _method == PaymentMethod.maya,
            onTap: _paying ? null : () => setState(() => _method = PaymentMethod.maya),
          ),
          const SizedBox(height: 10),
          const _MethodTile(label: 'Cash at pickup', sub: 'Not available in this prototype', badge: '₱', color: AppColors.textMuted, selected: false, onTap: null),
          const SizedBox(height: 12),
          const Notice(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: 'Demo — no real money. ', style: TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: 'This prototype only simulates GCash and Maya. Do not enter a real PIN.'),
            ])),
          ),
          const SizedBox(height: 4),
          if (mock is MockPaymentGateway)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Simulate a failed payment', style: AppText.body),
              subtitle: Text('For demos and testing', style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
              value: mock.failNext,
              onChanged: _paying ? null : (v) => setState(() => mock.failNext = v),
            ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton.icon(
          key: const Key('pay'),
          onPressed: _paying ? null : _pay,
          icon: _paying
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.lock_outline),
          label: Text(_paying ? 'Waiting for ${_method.label}…' : 'Pay ${peso(session.cartTotal)}'),
        ),
      ),
    );
  }

  Widget _failed(Session session) => Scaffold(
        appBar: AppBar(
          title: const Text('Payment'),
          actions: const [Padding(padding: EdgeInsets.only(right: 12), child: DemoTag())],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
          children: [
            const Center(
              child: CircleAvatar(
                radius: 48,
                backgroundColor: AppColors.primarySoft,
                child: Icon(Icons.error_outline, size: 48, color: AppColors.primaryDark),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Payment did not go through', textAlign: TextAlign.center, style: AppText.h2),
            const SizedBox(height: 6),
            Text(_error!, textAlign: TextAlign.center, style: AppText.body.copyWith(color: AppColors.textMuted)),
            const SizedBox(height: 24),
            if (!session.cartIsEmpty)
              AppCard(
                child: Column(children: [
                  SummaryRow('Amount', peso(session.cartTotal)),
                  SummaryRow('Method', _method.label),
                ]),
              ),
          ],
        ),
        bottomNavigationBar: BottomBar(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            FilledButton(onPressed: () => setState(() => _error = null), child: const Text('Try again')),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () => context.pop(), child: const Text('Back to my order')),
          ]),
        ),
      );
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.label,
    required this.sub,
    required this.badge,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String sub;
  final String badge;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null && !selected;
    return AppCard(
      onTap: onTap,
      color: selected ? AppColors.primarySoft : null,
      borderColor: selected ? AppColors.primary : null,
      padding: const EdgeInsets.all(14),
      child: Opacity(
        opacity: disabled ? .6 : 1,
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
            alignment: Alignment.center,
            child: Text(badge, style: AppText.body.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
              Text(sub, style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
            ]),
          ),
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: selected ? AppColors.primary : AppColors.textMuted),
        ]),
      ),
    );
  }
}
