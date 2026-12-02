import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'data/payment_gateway.dart';
import 'data/repository.dart';
import 'data/seed.dart';
import 'data/supabase_repository.dart';
import 'state/session.dart';

/// Demo clock. Stalls follow their opening hours, so for evening demos start
/// the app at lunchtime:
///   web:     add ?time=11:30 to the URL
///   Android: flutter run --dart-define=DEMO_TIME=11:30
/// Time then moves forward normally from that point.
/// Demo data only: the Supabase backend always uses the real time.
DateTime Function() demoClock() {
  final raw = Uri.base.queryParameters['time'] ?? const String.fromEnvironment('DEMO_TIME');
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(raw);
  if (m == null) return DateTime.now;
  final real = DateTime.now();
  final start = DateTime(real.year, real.month, real.day, int.parse(m[1]!), int.parse(m[2]!));
  final offset = start.difference(real);
  return () => DateTime.now().add(offset);
}

/// Backend: Supabase when the project keys are given at build time,
/// otherwise the in-memory demo data.
///   flutter run --dart-define-from-file=env.json
/// env.json (NOT in git, see env.example.json):
///   {"SUPABASE_URL": "https://xxxx.supabase.co", "SUPABASE_ANON_KEY": "..."}
const kSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
const kSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
bool get usingSupabase => kSupabaseUrl.isNotEmpty && kSupabaseAnonKey.isNotEmpty;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final QuickBiteRepository repo;
  if (usingSupabase) {
    // Real Manila time only: DEMO_TIME / ?time= work with the demo data.
    repo = await SupabaseRepository.connect(url: kSupabaseUrl, anonKey: kSupabaseAnonKey);
  } else {
    repo = DemoRepository(clock: demoClock());
  }
  await repo.init();
  runApp(QuickBiteApp(repo: repo, payments: MockPaymentGateway()));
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
    // Supabase keeps the login on the phone: skip the login screen if so.
    _session.restore();
    // Demo shortcut for presentations and screenshots (web):
    // ?demo=customer or ?demo=vendor signs in with the demo account.
    // Demo data only: the Supabase backend has no built-in demo accounts.
    final as = usingSupabase ? null : Uri.base.queryParameters['demo'];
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
