import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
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

  void _submit() {
    setState(() => _submitted = true);
    if (!_form.currentState!.validate()) return;
    final err = context.read<Session>().signIn(email: _email.text.trim(), password: _password.text);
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
              const FieldLabel('University email'),
              TextFormField(
                key: const Key('email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(prefixIcon: Icon(Icons.mail_outline), hintText: 'name@g.batstate-u.edu.ph'),
                validator: validateEmail,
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
                child: Text('Prototype: accounts, stalls and payments are demo data. No real money moves. Vendor accounts are set up by the QuickBite team.'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String? validateEmail(String? v) {
  final t = v?.trim() ?? '';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) return 'Enter your university email.';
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
