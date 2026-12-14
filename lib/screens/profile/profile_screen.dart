import 'dart:io';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/custom_text_field.dart';
import '../../state/auth_model.dart';
import '../../state/profile_model.dart';
import '../../state/settings_model.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.onBranches});
  final VoidCallback? onBranches;

  Future<void> _signOut(BuildContext context) async {
    final auth = context.read<AuthModel>();
    final success = await auth.signOut();
    if (!success && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(auth.error!)));
    }
  }

  Future<void> _testCrash(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Тестовий збій'),
        content: const Text(
          'Застосунок аварійно завершиться для перевірки Crashlytics. Продовжити?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Продовжити'),
          ),
        ],
      ),
    );
    if (confirmed == true) FirebaseCrashlytics.instance.crash();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileModel>();
    final settings = context.watch<SettingsModel>();
    final auth = context.watch<AuthModel>();
    if (profile.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Профіль')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => const _EditProfileDialog(),
              ),
              child: CircleAvatar(
                radius: 48,
                foregroundImage: profile.photoBytes != null
                    ? MemoryImage(profile.photoBytes!)
                    : (profile.user?.photoURL == null
                          ? null
                          : NetworkImage(profile.user!.photoURL!)),
                child: Text(
                  profile.initials,
                  style: const TextStyle(fontSize: 30),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            profile.displayName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(profile.user?.email ?? '', textAlign: TextAlign.center),
          const SizedBox(height: 24),
          if (profile.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                profile.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Редагувати профіль'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => const _EditProfileDialog(),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: const Text('Змінити пароль'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => const _ChangePasswordDialog(),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Відділення'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onBranches,
                ),
                SwitchListTile(
                  title: const Text('Темна тема'),
                  secondary: const Icon(Icons.nightlight_round),
                  value: settings.isDark,
                  onChanged: settings.isBusy
                      ? null
                      : (value) async {
                          final success = await settings.setDark(value);
                          if (!success && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(settings.error!)),
                            );
                          }
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: Text(auth.isBusy ? 'Вихід...' : 'Вийти з акаунта'),
              enabled: !auth.isBusy && !profile.isBusy,
              onTap: () => _signOut(context),
            ),
          ),
          if (kDebugMode &&
              !kIsWeb &&
              defaultTargetPlatform == TargetPlatform.android) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _testCrash(context),
              icon: const Icon(Icons.bug_report_outlined),
              label: const Text('Згенерувати тестовий збій'),
            ),
          ],
        ],
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog();
  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  XFile? _pickedPhoto;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: context.read<ProfileModel>().displayName,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 256,
      maxHeight: 256,
    );
    if (photo != null && mounted) setState(() => _pickedPhoto = photo);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final success = await context.read<ProfileModel>().updateWithPhoto(
      name: _name.text,
      photo: _pickedPhoto,
    );
    if (success && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileModel>();
    return PopScope(
      canPop: !profile.isBusy,
      child: AlertDialog(
        title: const Text('Редагувати профіль'),
        content: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundImage: _pickedPhoto != null
                      ? FileImage(File(_pickedPhoto!.path))
                      : (profile.photoBytes != null
                            ? MemoryImage(profile.photoBytes!)
                            : (profile.user?.photoURL == null
                                  ? null
                                  : NetworkImage(profile.user!.photoURL!))),
                  child:
                      _pickedPhoto == null &&
                          profile.photoBytes == null &&
                          profile.user?.photoURL == null
                      ? Text(profile.initials)
                      : null,
                ),
                TextButton.icon(
                  onPressed: profile.isBusy ? null : _pickPhoto,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(
                    _pickedPhoto == null ? 'Вибрати фото' : 'Змінити фото',
                  ),
                ),
                CustomTextField(
                  label: "Ім'я та прізвище",
                  controller: _name,
                  validator: (value) =>
                      value?.trim().isNotEmpty == true ? null : "Введіть ім'я.",
                ),
                if (profile.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      profile.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (profile.isBusy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: profile.isBusy ? null : () => Navigator.pop(context),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: profile.isBusy ? null : _save,
            child: const Text('Зберегти'),
          ),
        ],
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();
  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final success = await context.read<ProfileModel>().changePassword(
      _current.text,
      _new.text,
    );
    if (!mounted || !success) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Пароль успішно змінено.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileModel>();
    return PopScope(
      canPop: !profile.isBusy,
      child: AlertDialog(
        title: const Text('Змінити пароль'),
        content: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AbsorbPointer(
                  absorbing: profile.isBusy,
                  child: Column(
                    children: [
                      CustomTextField(
                        label: 'Поточний пароль',
                        controller: _current,
                        obscureText: _obscure,
                        validator: (v) => (v?.isEmpty ?? true)
                            ? 'Введіть поточний пароль.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'Новий пароль',
                        controller: _new,
                        obscureText: _obscure,
                        validator: (v) =>
                            (v?.length ?? 0) < 6 ? 'Мінімум 6 символів.' : null,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'Підтвердження пароля',
                        controller: _confirm,
                        obscureText: _obscure,
                        validator: (v) =>
                            v != _new.text ? 'Паролі не збігаються.' : null,
                      ),
                      TextButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        child: Text(
                          _obscure ? 'Показати пароль' : 'Приховати пароль',
                        ),
                      ),
                    ],
                  ),
                ),
                if (profile.error != null)
                  Text(
                    profile.error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (profile.isBusy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: profile.isBusy ? null : () => Navigator.pop(context),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: profile.isBusy ? null : _save,
            child: const Text('Зберегти'),
          ),
        ],
      ),
    );
  }
}
