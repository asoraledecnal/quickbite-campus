import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repository.dart' show LoginRules, QuickBiteRepository;
import '../../domain/models.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';
import 'login_screen.dart';

/// Create an account. First choose what the account is for:
///   - Ordering food: the user type (Student, Faculty, Staff, Guard, Other)
///     is chosen here, once.
///   - Running a stall: the owner registers their stall (name, place, hours).
///     On the real backend the stall stays hidden from customers until the
///     QuickBite team approves it, so nobody can pose as an existing stall.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

enum _AccountKind { customer, vendor }

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _username = TextEditingController();
  final _stallName = TextEditingController();
  final _location = TextEditingController(text: 'Main canteen');
  _AccountKind _kind = _AccountKind.customer;
  UserRole? _role;
  TimeOfDay _opens = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _closes = const TimeOfDay(hour: 17, minute: 0);
  bool _hide = true;
  bool _submitted = false;
  bool _busy = false;
  String? _error;

  static const _roles = [UserRole.student, UserRole.faculty, UserRole.staff, UserRole.guard, UserRole.other];

  bool get _vendor => _kind == _AccountKind.vendor;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm, _username, _stallName, _location]) {
      c.dispose();
    }
    super.dispose();
  }

  static int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _submit() async {
    setState(() => _submitted = true);
    final fieldsOk = _form.currentState!.validate();
    final hoursOk = !_vendor || _minutes(_closes) - _minutes(_opens) >= 10;
    if (!fieldsOk || (!_vendor && _role == null) || !hoursOk) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final session = context.read<Session>();
    final err = _vendor
        ? await session.createVendorAccountAsync(
            name: _name.text,
            email: _email.text,
            password: _password.text,
            stallName: _stallName.text,
            location: _location.text,
            opensAt: _minutes(_opens),
            closesAt: _minutes(_closes),
            username: _username.text,
          )
        : await session.createAccountAsync(
            name: _name.text, email: _email.text, password: _password.text, role: _role!, username: _username.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
    if (err == null) context.go(_vendor ? '/vendor' : '/home');
  }

  String get _usernameLabel => _vendor
      ? 'Username (optional)'
      : _role == UserRole.student
          ? 'SR-Code (optional)'
          : 'Username or nickname (optional)';

  String get _usernameHint => _vendor
      ? 'nenas-ricemeals'
      : _role == UserRole.student
          ? '23-02199'
          : 'jdelacruz';

  Future<void> _pickTime(bool opening) async {
    final t = await showTimePicker(context: context, initialTime: opening ? _opens : _closes);
    if (t != null) setState(() => opening ? _opens = t : _closes = t);
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = context.read<QuickBiteRepository>().isDemo;
    final roleMissing = _submitted && !_vendor && _role == null;
    final hoursBad = _submitted && _vendor && _minutes(_closes) - _minutes(_opens) < 10;
    final muted = AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400);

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
              const FieldLabel('This account is for'),
              Row(children: [
                Expanded(
                  child: _KindCard(
                    key: const Key('kind-customer'),
                    icon: Icons.restaurant_outlined,
                    title: 'Ordering food',
                    subtitle: 'Students, faculty, staff, guards',
                    selected: !_vendor,
                    onTap: () => setState(() => _kind = _AccountKind.customer),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _KindCard(
                    key: const Key('kind-vendor'),
                    icon: Icons.storefront_outlined,
                    title: 'I run a stall',
                    subtitle: 'Sell food on QuickBite',
                    selected: _vendor,
                    onTap: () => setState(() => _kind = _AccountKind.vendor),
                  ),
                ),
              ]),
              FieldLabel(_vendor ? 'Your name (owner)' : 'Full name'),
              TextFormField(
                key: const Key('su-name'),
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline), hintText: 'Juan Dela Cruz'),
                validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your name.' : null,
              ),
              FieldLabel(_vendor ? 'Email' : 'University email'),
              TextFormField(
                key: const Key('su-email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.mail_outline),
                  hintText: _vendor ? 'yourname@gmail.com' : 'name@g.batstate-u.edu.ph',
                ),
                validator: validateEmail,
              ),
              FieldLabel(_usernameLabel),
              TextFormField(
                key: const Key('su-username'),
                controller: _username,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newUsername],
                decoration: InputDecoration(prefixIcon: const Icon(Icons.badge_outlined), hintText: _usernameHint),
                validator: LoginRules.problem,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 2),
                child: Text('Optional. You can sign in with this instead of your email.', style: muted),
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
              if (!_vendor) ...[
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
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 2),
                  child: roleMissing
                      ? Text('Choose what you are on campus.', style: AppText.caption.copyWith(color: AppColors.primaryDark))
                      : Text('You choose this once. It helps stalls know who orders.', style: muted),
                ),
              ] else ...[
                const FieldLabel('Stall name'),
                TextFormField(
                  key: const Key('su-stall'),
                  controller: _stallName,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 40,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.storefront_outlined), hintText: "Aling Nena's Rice Meals", counterText: ''),
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Enter the name of your stall.' : null,
                ),
                const FieldLabel('Where is it on campus?'),
                TextFormField(
                  key: const Key('su-location'),
                  controller: _location,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 40,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.place_outlined), counterText: ''),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter where customers pick up.' : null,
                ),
                const FieldLabel('Opening hours'),
                HoursRow(opens: _opens, closes: _closes, onPick: _pickTime),
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 2),
                  child: hoursBad
                      ? Text('Closing time must be after opening time.', style: AppText.caption.copyWith(color: AppColors.primaryDark))
                      : Text('You can change these later in Menu & stock > Edit stall.', style: muted),
                ),
                const SizedBox(height: 12),
                Notice(
                  icon: Icons.verified_user_outlined,
                  child: Text(isDemo
                      ? 'Demo: your stall opens right away so you can try it.'
                      : 'The QuickBite team checks every new stall before customers can see it. You can set up your menu and photos while you wait.'),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Notice(key: const Key('signupError'), error: true, icon: Icons.error_outline, child: Text(_error!)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('createAccount'),
                onPressed: _busy ? null : _submit,
                child: Text(_busy ? 'Creating account...' : _vendor ? 'Register my stall' : 'Create account'),
              ),
              const SizedBox(height: 8),
              Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('Already have an account?', style: AppText.body.copyWith(color: AppColors.textMuted)),
                TextButton(onPressed: () => context.pop(), child: const Text('Sign in')),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _KindCard extends StatelessWidget {
  const _KindCard({super.key, required this.icon, required this.title, required this.subtitle, required this.selected, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: AppCard(
          onTap: onTap,
          color: selected ? AppColors.primarySoft : null,
          borderColor: selected ? AppColors.primary : null,
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: selected ? AppColors.primaryDark : AppColors.textMuted),
            const SizedBox(height: 6),
            Text(title, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
            Text(subtitle, style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
          ]),
        ),
      );
}

/// Opening and closing time, each a button that opens a time picker. The
/// label sits above the time so it fits on small phones. Also used in Edit stall.
class HoursRow extends StatelessWidget {
  const HoursRow({super.key, required this.opens, required this.closes, required this.onPick});
  final TimeOfDay opens;
  final TimeOfDay closes;
  final void Function(bool opening) onPick;

  Widget _button(BuildContext context, {required Key key, required String label, required TimeOfDay time, required IconData icon, required VoidCallback onTap}) =>
      Semantics(
        button: true,
        label: '$label ${time.format(context)}. Tap to change.',
        excludeSemantics: true,
        child: AppCard(
          key: key,
          onTap: onTap,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            Icon(icon, size: 20, color: AppColors.primaryDark),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(time.format(context), style: AppText.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                ),
              ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: _button(context,
              key: const Key('pick-opens'), label: 'Opens', time: opens, icon: Icons.wb_sunny_outlined, onTap: () => onPick(true)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _button(context,
              key: const Key('pick-closes'), label: 'Closes', time: closes, icon: Icons.nightlight_outlined, onTap: () => onPick(false)),
        ),
      ]);
}
