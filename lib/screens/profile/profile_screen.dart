import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
                foregroundImage: profile.user?.photoURL == null
                    ? null
                    : NetworkImage(profile.user!.photoURL!),
                onForegroundImageError: profile.user?.photoURL == null
                    ? null
                    : (_, _) {},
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
  static const _photos = [
    'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=256&h=256&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=256&h=256&fit=crop&crop=faces',
    'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=256&h=256&fit=crop&crop=faces',
  ];
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _photo;
  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileModel>();
    _name = TextEditingController(text: profile.displayName);
    _photo = TextEditingController(text: profile.user?.photoURL);
  }

  @override
  void dispose() {
    _name.dispose();
    _photo.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final success = await context.read<ProfileModel>().update(
      name: _name.text,
      photoUrl: _photo.text,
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
                AbsorbPointer(
                  absorbing: profile.isBusy,
                  child: Column(
                    children: [
                      CustomTextField(
                        label: "Ім'я та прізвище",
                        controller: _name,
                        validator: (v) => (v?.trim().isEmpty ?? true)
                            ? 'Введіть ім’я.'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: 'Посилання на фото (необов’язково)',
                        controller: _photo,
                        keyboardType: TextInputType.url,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return null;
                          final uri = Uri.tryParse(v.trim());
                          return uri?.scheme == 'https' &&
                                  (uri?.host.isNotEmpty ?? false)
                              ? null
                              : 'Вкажіть HTTPS-посилання.';
                        },
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          ...List.generate(
                            _photos.length,
                            (i) => ActionChip(
                              label: Text('Фото ${i + 1}'),
                              onPressed: () => _photo.text = _photos[i],
                            ),
                          ),
                          ActionChip(
                            label: const Text('Без фото'),
                            onPressed: () => _photo.clear(),
                          ),
                        ],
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
