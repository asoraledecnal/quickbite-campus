import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'data/payment_gateway.dart';
import 'data/repository.dart';
import 'data/seed.dart';
import 'state/session.dart';

/// Demo clock. Stalls follow their opening hours, so for evening demos start
/// the app at lunchtime:
///   web:     add ?time=11:30 to the URL
///   Android: flutter run --dart-define=DEMO_TIME=11:30
/// Time then moves forward normally from that point.
DateTime Function() demoClock() {
  final raw = Uri.base.queryParameters['time'] ?? const String.fromEnvironment('DEMO_TIME');
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(raw);
  if (m == null) return DateTime.now;
  final real = DateTime.now();
  final start = DateTime(real.year, real.month, real.day, int.parse(m[1]!), int.parse(m[2]!));
  final offset = start.difference(real);
  return () => DateTime.now().add(offset);
}

void main() {
  runApp(QuickBiteApp(repo: DemoRepository(clock: demoClock()), payments: MockPaymentGateway()));
}

/// Widest the app gets. QuickBite is a phone app: on a tablet, desktop or
/// browser window it shows as a centered phone-width column
/// (see .claude/skills/flutter-build-responsive-layout).
const kMaxAppWidth = 480.0;

class QuickBiteApp extends StatefulWidget {
  const QuickBiteApp({super.key, required this.repo, required this.payments});
  final QuickBiteRepository repo;
  final PaymentGateway payments;

  @override
  State<QuickBiteApp> createState() => _QuickBiteAppState();
}

class _QuickBiteAppState extends State<QuickBiteApp> {
  late final Session _session = Session(widget.repo, widget.payments);
  late final GoRouter _router = buildRouter(_session);

  @override
  void initState() {
    super.initState();
    // Demo shortcut for presentations and screenshots (web):
    // ?demo=customer or ?demo=vendor signs in with the demo account.
    final as = Uri.base.queryParameters['demo'];
    if (as == 'customer') _session.signIn(email: kDemoCustomerEmail, password: kDemoPassword);
    if (as == 'vendor') _session.signIn(email: kDemoVendorEmail, password: kDemoPassword);
  }

  @override
  void dispose() {
    _router.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider<QuickBiteRepository>.value(value: widget.repo),
          ChangeNotifierProvider<Session>.value(value: _session),
          Provider<PaymentGateway>.value(value: widget.payments),
        ],
        child: MaterialApp.router(
          title: 'QuickBite Campus',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          routerConfig: _router,
          builder: (context, child) => LayoutBuilder(
            builder: (context, c) {
              if (c.maxWidth <= kMaxAppWidth) return child!;
              return ColoredBox(
                color: AppColors.border,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: kMaxAppWidth),
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(size: Size(kMaxAppWidth, c.maxHeight)),
                      child: ClipRect(child: child),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
}
