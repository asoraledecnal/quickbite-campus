import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repository.dart';
import '../../domain/models.dart';
import '../../domain/order_rules.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart' show FieldLabel;
import '../auth/signup_screen.dart' show HoursRow;

/// Vendor screens to change the stall and the menu:
///   - Add dish / Edit dish: name, category, price, daily limit, food photo
///   - Edit stall: stall name and picture
/// Photos come from the camera or the gallery (image_picker). The repository
/// stores them: Supabase Storage on the real backend, the phone file in demo.

/// Asks "Take photo / Choose from gallery / Remove photo" and returns the
/// picked file, or [PhotoChoice.removed], or null when cancelled.
Future<Object?> pickPhoto(BuildContext context, {required bool hasPhoto}) async {
  final source = await showModalBottomSheet<Object>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          key: const Key('photo-camera'),
          leading: const Icon(Icons.photo_camera_outlined),
          title: const Text('Take a photo'),
          onTap: () => Navigator.pop(c, ImageSource.camera),
        ),
        ListTile(
          key: const Key('photo-gallery'),
          leading: const Icon(Icons.photo_library_outlined),
          title: const Text('Choose from gallery'),
          onTap: () => Navigator.pop(c, ImageSource.gallery),
        ),
        if (hasPhoto)
          ListTile(
            key: const Key('photo-remove'),
            leading: const Icon(Icons.delete_outline),
            title: const Text('Remove photo'),
            onTap: () => Navigator.pop(c, PhotoChoice.removed),
          ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (source is! ImageSource) return source;
  // Resized and compressed on the phone so uploads stay small (about 100-300 KB).
  return ImagePicker().pickImage(source: source, maxWidth: 1080, maxHeight: 1080, imageQuality: 80);
}

enum PhotoChoice { removed }

/// Big tappable photo area used by both edit screens.
class _PhotoField extends StatelessWidget {
  const _PhotoField({required this.photo, required this.icon, required this.onTap, required this.busy, required this.label});
  final String? photo;
  final IconData icon;
  final VoidCallback onTap;
  final bool busy;
  final String label;

  @override
  Widget build(BuildContext context) {
    final empty = Container(
      color: AppColors.tiles[0],
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 48, color: AppColors.primaryDark),
        const SizedBox(height: 8),
        Text(label, style: AppText.body.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
      ]),
    );
    return Semantics(
      button: true,
      label: photo == null ? label : 'Change photo',
      child: InkWell(
        key: const Key('photoField'),
        onTap: busy ? null : onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(fit: StackFit.expand, children: [
              photo == null ? empty : photoImage(photo!, fallback: empty),
              if (photo != null)
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.photo_camera_outlined, color: Colors.white, size: 18),
                        const SizedBox(width: 6),
                        Text('Change photo', style: AppText.caption.copyWith(color: Colors.white)),
                      ]),
                    ),
                  ),
                ),
              if (busy) const ColoredBox(color: Colors.white54, child: Center(child: CircularProgressIndicator())),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Shared photo handling for the two edit screens.
mixin _PhotoEditing<T extends StatefulWidget> on State<T> {
  String? photo;
  bool uploading = false;
  String? error;

  String get storeId;

  Future<void> changePhoto() async {
    final picked = await pickPhoto(context, hasPhoto: photo != null);
    if (!mounted || picked == null) return;
    if (picked == PhotoChoice.removed) {
      setState(() => photo = null);
      return;
    }
    setState(() {
      uploading = true;
      error = null;
    });
    try {
      final url = await context.read<QuickBiteRepository>().uploadPhoto(storeId, picked as XFile);
      if (mounted) setState(() => photo = url);
    } on OrderRuleException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }
}

// ---------------------------------------------------------------------------

class DishEditScreen extends StatefulWidget {
  /// [item] null = add a new dish to [storeId].
  const DishEditScreen({super.key, required this.storeId, this.item});
  final String storeId;
  final MenuItem? item;

  @override
  State<DishEditScreen> createState() => _DishEditScreenState();
}

class _DishEditScreenState extends State<DishEditScreen> with _PhotoEditing {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _category = TextEditingController(text: widget.item?.category ?? '');
  late final _price = TextEditingController(text: widget.item == null ? '' : _pesos(widget.item!.price));
  late final _limit = TextEditingController(text: widget.item?.dailyLimit?.toString() ?? '');
  bool _saving = false;

  @override
  String get storeId => widget.storeId;

  bool get _isNew => widget.item == null;

  @override
  void initState() {
    super.initState();
    photo = widget.item?.photo;
  }

  @override
  void dispose() {
    for (final c in [_name, _category, _price, _limit]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _pesos(int centavos) =>
      centavos % 100 == 0 ? '${centavos ~/ 100}' : (centavos / 100).toStringAsFixed(2);

  /// "75" or "75.50" -> centavos; null when not a number.
  static int? _centavos(String s) {
    final v = double.tryParse(s.trim());
    return v == null ? null : (v * 100).round();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      error = null;
    });
    final limit = _limit.text.trim();
    final limitValue = limit.isEmpty ? null : int.tryParse(limit);
    final draft = MenuItem(
      id: widget.item?.id ?? '',
      storeId: widget.storeId,
      name: _name.text,
      category: _category.text,
      price: _centavos(_price.text)!,
      isAvailable: widget.item?.isAvailable ?? true,
      dailyLimit: limitValue,
      photo: photo,
    );
    try {
      await context.read<QuickBiteRepository>().saveMenuItem(draft);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isNew ? '${draft.name.trim()} added to your menu.' : 'Changes saved.')));
      Navigator.pop(context);
    } on OrderRuleException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final name = widget.item!.name;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete $name?'),
        content: const Text('It leaves your menu and customers can no longer order it. This cannot be undone. Orders already placed keep their receipt.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep it')),
          TextButton(
            key: const Key('confirmDelete'),
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await context.read<QuickBiteRepository>().deleteMenuItem(widget.item!.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$name deleted.')));
      Navigator.pop(context);
    } on OrderRuleException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<QuickBiteRepository>();
    final categories = {for (final m in repo.menuFor(widget.storeId)) m.category}.toList()..sort();
    final busy = _saving || uploading;

    return Scaffold(
      appBar: AppBar(title: Text(_isNew ? 'Add a dish' : 'Edit dish')),
      body: SafeArea(
        top: false,
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              _PhotoField(
                photo: photo,
                icon: iconForDish(_name.text),
                busy: uploading,
                label: 'Add a photo of the food',
                onTap: changePhoto,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 2),
                child: Text('A clear photo helps customers choose. Take it in good light.',
                    style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
              ),
              const FieldLabel('Name of the dish'),
              TextFormField(
                key: const Key('dish-name'),
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 60,
                decoration: const InputDecoration(hintText: 'Chicken adobo with rice', counterText: ''),
                onChanged: (_) => setState(() {}), // updates the icon when there is no photo
                validator: (v) => (v == null || v.trim().length < 2) ? 'Enter the name of the dish.' : null,
              ),
              const FieldLabel('Category'),
              TextFormField(
                key: const Key('dish-category'),
                controller: _category,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Rice meals, Snacks, Drinks...'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Choose or type a category.' : null,
              ),
              if (categories.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final c in categories)
                    AppChoiceChip(
                      label: c,
                      selected: _category.text.trim() == c,
                      onSelected: () => setState(() => _category.text = c),
                    ),
                ]),
              ],
              const FieldLabel('Price (₱)'),
              TextFormField(
                key: const Key('dish-price'),
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                decoration: const InputDecoration(prefixText: '₱ ', hintText: '75'),
                validator: (v) {
                  final c = _centavos(v ?? '');
                  if (c == null || c <= 0) return 'Enter a price above ₱0.';
                  if (c > MenuRules.maxPrice) return 'The price looks too high. Check it again.';
                  return null;
                },
              ),
              const FieldLabel('Daily limit (optional)'),
              TextFormField(
                key: const Key('dish-limit'),
                controller: _limit,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 4,
                decoration: const InputDecoration(hintText: 'Leave empty if there is no limit', counterText: ''),
                validator: (v) {
                  if (v == null || v.isEmpty) return null;
                  final n = int.tryParse(v);
                  return (n == null || n < 1) ? 'Use 1 to 9999, or leave it empty.' : null;
                },
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 2),
                child: Text('How many you cook per day. It shows "Sold out" once they are all ordered.',
                    style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Notice(key: const Key('dishError'), error: true, icon: Icons.error_outline, child: Text(error!)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('saveDish'),
                onPressed: busy ? null : _save,
                child: Text(_saving ? 'Saving...' : _isNew ? 'Add to menu' : 'Save changes'),
              ),
              if (!_isNew) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('deleteDish'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                    side: const BorderSide(color: AppColors.primaryDark),
                  ),
                  onPressed: busy ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete dish'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class StallEditScreen extends StatefulWidget {
  const StallEditScreen({super.key, required this.store});
  final Store store;

  @override
  State<StallEditScreen> createState() => _StallEditScreenState();
}

class _StallEditScreenState extends State<StallEditScreen> with _PhotoEditing {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.store.name);
  late TimeOfDay _opens = TimeOfDay(hour: widget.store.opensAt ~/ 60, minute: widget.store.opensAt % 60);
  late TimeOfDay _closes = TimeOfDay(hour: widget.store.closesAt ~/ 60, minute: widget.store.closesAt % 60);
  bool _saving = false;

  static int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pickTime(bool opening) async {
    final t = await showTimePicker(context: context, initialTime: opening ? _opens : _closes);
    if (t != null) setState(() => opening ? _opens = t : _closes = t);
  }

  @override
  String get storeId => widget.store.id;

  @override
  void initState() {
    super.initState();
    photo = widget.store.photo;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      error = null;
    });
    try {
      await context.read<QuickBiteRepository>().updateStore(widget.store.id,
          name: _name.text, photo: photo, opensAt: _minutes(_opens), closesAt: _minutes(_closes));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stall saved.')));
      Navigator.pop(context);
    } on OrderRuleException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edit stall')),
        body: SafeArea(
          top: false,
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                _PhotoField(
                  photo: photo,
                  icon: iconForStore(widget.store.icon),
                  busy: uploading,
                  label: 'Add a picture of your stall',
                  onTap: changePhoto,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 2),
                  child: Text('Customers see this on the home screen. A photo of your counter or signboard works well.',
                      style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
                ),
                const FieldLabel('Stall name'),
                TextFormField(
                  key: const Key('stall-name'),
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 40,
                  decoration: const InputDecoration(counterText: ''),
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Enter the stall name.' : null,
                ),
                const FieldLabel('Opening hours'),
                HoursRow(opens: _opens, closes: _closes, onPick: _pickTime),
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 2),
                  child: Text('Customers can only pick pickup times inside these hours. Orders already placed keep their time.',
                      style: AppText.caption.copyWith(color: AppColors.textMuted, fontWeight: FontWeight.w400)),
                ),
                const SizedBox(height: 8),
                Notice(
                  icon: Icons.place_outlined,
                  child: Text('${widget.store.location}. To move your stall, message the QuickBite team.'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Notice(error: true, icon: Icons.error_outline, child: Text(error!)),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('saveStall'),
                  onPressed: _saving || uploading ? null : _save,
                  child: Text(_saving ? 'Saving...' : 'Save'),
                ),
              ],
            ),
          ),
        ),
      );
}
