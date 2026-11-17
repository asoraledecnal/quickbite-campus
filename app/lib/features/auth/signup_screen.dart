import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';
import 'login_screen.dart';

/// Create an account. The user type (Student, Faculty, Staff, Guard, Other)
/// is chosen here, once. Vendor accounts are set up by the QuickBite team.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  UserRole? _role;
  bool _hide = true;
  bool _submitted = false;
  String? _error;

  static const _roles = [UserRole.student, UserRole.faculty, UserRole.staff, UserRole.guard, UserRole.other];

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    setState(() => _submitted = true);
    final fieldsOk = _form.currentState!.validate();
    if (!fieldsOk || _role == null) return;
    final err = context.read<Session>().createAccount(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          role: _role!,
        );
    setState(() => _error = err);
    if (err == null) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final roleMissing = _submitted && _role == null;
    return Scaffold(
      appBar: AppBar(title: const Text('Create an account')),
      body: SafeArea(
        top: false,
        child: Form(
          key: _form,
          autovalidateMode: _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Text('For everyone at BatStateU Alangilan: students, faculty, staff and guards.',
                  style: AppText.body.copyWith(color: AppColors.textMuted)),
              const FieldLabel('Full name'),
              TextFormField(
                key: const Key('su-name'),
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline), hintText: 'Juan Dela Cruz'),
                validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your name.' : null,
              ),
              const FieldLabel('University email'),
              TextFormField(
                key: const Key('su-email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(prefixIcon: Icon(Icons.mail_outline), hintText: 'name@g.batstate-u.edu.ph'),
                validator: validateEmail,
              ),
              const FieldLabel('Password'),
              TextFormField(
                key: const Key('su-password'),
                controller: _password,
                obscureText: _hide,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline),
                  hintText: 'At least 8 characters',
                  suffixIcon: IconButton(
                    tooltip: _hide ? 'Show password' : 'Hide password',
                    icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                validator: (v) => (v == null || v.length < 8) ? 'Use at least 8 characters.' : null,
              ),
              const FieldLabel('Confirm password'),
              TextFormField(
                key: const Key('su-confirm'),
                controller: _confirm,
                obscureText: _hide,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.lock_outline), hintText: 'Type it again'),
                validator: (v) => v != _password.text ? 'Passwords do not match.' : null,
              ),
              const FieldLabel('I am a'),
              Semantics(
                label: 'User type',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final r in _roles)
                      AppChoiceChip(
                        key: Key('role-${r.name}'),
                        label: r.label,
                        selected: _role == r,
                        onSelected: () => setState(() => _role = r),
                      ),
                  ],
                ),
              ),
              if (roleMissing)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 12),
                  child: Text('Choose what you are on campus.', style: AppText.caption.copyWith(color: AppColors.primaryDark)),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 2),
                  child: Text('You choose this once. It helps stalls know who orders.',
                      style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
                ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Notice(key: const Key('signupError'), error: true, icon: Icons.error_outline, child: Text(_error!)),
              ],
              const SizedBox(height: 24),
              FilledButton(key: const Key('createAccount'), onPressed: _submit, child: const Text('Create account')),
              const SizedBox(height: 8),
              Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('Already have an account?', style: AppText.body.copyWith(color: AppColors.textMuted)),
                TextButton(onPressed: () => context.pop(), child: const Text('Sign in')),
              ]),
              const SizedBox(height: 8),
              const Notice(
                icon: Icons.storefront_outlined,
                child: Text('Run a stall? Vendor accounts are set up by the QuickBite team, not here.'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
