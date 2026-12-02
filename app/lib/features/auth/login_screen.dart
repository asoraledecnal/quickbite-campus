import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repository.dart';
import '../../data/seed.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';

/// Sign in with email and password. The user type is NOT chosen here:
/// it was chosen once, when the account was created.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (!_form.currentState!.validate()) return;
    final err = await context.read<Session>().signInAsync(email: _email.text.trim(), password: _password.text);
    if (!mounted) return;
    setState(() => _error = err);
    // On success the router redirects to Home or the vendor dashboard.
  }

  void _demo(String email) {
    _email.text = email;
    _password.text = kDemoPassword;
    _submit();
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = context.read<QuickBiteRepository>().isDemo;
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _form,
          autovalidateMode: _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 36, 16, 24),
            children: [
              const Center(child: QuickBiteLogo()),
              const SizedBox(height: 14),
              const Text('QuickBite Campus', textAlign: TextAlign.center, style: AppText.h1),
              const SizedBox(height: 4),
              Text('Order ahead. Pick up on time.\nBatStateU Alangilan',
                  textAlign: TextAlign.center, style: AppText.body.copyWith(color: AppColors.textMuted)),
              const SizedBox(height: 28),
              const FieldLabel('Email, SR-Code or username'),
              TextFormField(
                key: const Key('email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.username, AutofillHints.email],
                decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline), hintText: '23-02199 or name@g.batstate-u.edu.ph'),
                validator: validateLogin,
              ),
              const FieldLabel('Password'),
              TextFormField(
                key: const Key('password'),
                controller: _password,
                obscureText: _hide,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline),
                  hintText: 'Password',
                  suffixIcon: IconButton(
                    tooltip: _hide ? 'Show password' : 'Hide password',
                    icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Enter your password.' : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Notice(key: const Key('loginError'), error: true, icon: Icons.error_outline, child: Text(_error!)),
              ],
              const SizedBox(height: 24),
              FilledButton(key: const Key('signIn'), onPressed: _submit, child: const Text('Sign in')),
              const SizedBox(height: 8),
              Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('New to QuickBite?', style: AppText.body.copyWith(color: AppColors.textMuted)),
                TextButton(key: const Key('goSignUp'), onPressed: () => context.push('/signup'), child: const Text('Create an account')),
              ]),
              if (!isDemo) ...[
                const SizedBox(height: 8),
                const Notice(
                  icon: Icons.storefront_outlined,
                  child: Text('Run a stall on campus? Tap "Create an account" and choose "I run a stall".'),
                ),
              ],
              if (isDemo) ..._demoSection(),
            ],
          ),
        ),
      ),
    );
  }

  /// Demo accounts exist only in the in-memory demo data.
  List<Widget> _demoSection() => [
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              Text('Try the demo', textAlign: TextAlign.center, style: AppText.caption.copyWith(color: AppColors.textMuted)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('demoCustomer'),
                    onPressed: () => _demo(kDemoCustomerEmail),
                    child: const Text('Customer'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    key: const Key('demoVendor'),
                    onPressed: () => _demo(kDemoVendorEmail),
                    child: const Text('Vendor'),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              const Notice(
                icon: Icons.science_outlined,
                child: Text('Demo: accounts, stalls and payments are sample data and reset when you close the app. No real money moves.'),
              ),
      ];
}

/// Login field: an email, or a username / SR-Code / stall name.
String? validateLogin(String? v) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return 'Enter your email, SR-Code or username.';
  if (t.contains('@')) return validateEmail(t);
  return null;
}

String? validateEmail(String? v) {
  final t = v?.trim() ?? '';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) return 'Enter a valid email address.';
  return null;
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(text, style: AppText.caption.copyWith(fontWeight: FontWeight.w600)),
      );
}
