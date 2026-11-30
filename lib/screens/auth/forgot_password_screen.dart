import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../state/auth_model.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  Timer? _timer;
  bool _emailSent = false;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthModel>();
    _emailSent = auth.hasSentResetEmail;
    _startCooldown(auth.resetCooldown);
  }

  void _startCooldown(Duration remaining) {
    _timer?.cancel();
    _seconds = (remaining.inMilliseconds / 1000).ceil();
    if (_seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _seconds--;
        if (_seconds <= 0) {
          _seconds = 0;
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_seconds > 0 || !_formKey.currentState!.validate()) return;
    final auth = context.read<AuthModel>();
    final success = await auth.resetPassword(_email.text);
    if (!mounted) return;
    if (success) {
      setState(() {
        _emailSent = true;
        _startCooldown(auth.resetCooldown);
      });
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Лист для відновлення надіслано.'
              : (auth.error ?? 'Спробуйте ще раз.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Відновлення пароля')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Введіть адресу, щоб отримати лист для скидання пароля. '
                'Після зміни пароля поверніться сюди та увійдіть.',
              ),
              const SizedBox(height: 24),
              CustomTextField(
                label: 'Email',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.mail_outline,
                autofillHints: const [AutofillHints.email],
                validator: (v) =>
                    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(v?.trim() ?? '')
                    ? null
                    : 'Введіть коректну електронну адресу.',
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                text: _seconds > 0
                    ? 'Повторно надіслати через $_seconds с'
                    : _emailSent
                    ? 'Надіслати лист повторно'
                    : 'Надіслати лист',
                isLoading: auth.isBusy,
                onPressed: auth.isBusy || _seconds > 0 ? null : _send,
              ),
              if (_emailSent) ...[
                const SizedBox(height: 12),
                const Text(
                  'Перевірте пошту та змініть пароль за посиланням у листі.',
                ),
              ],
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  _emailSent
                      ? 'Я вже змінив пароль — увійти'
                      : 'Повернутися до входу',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
