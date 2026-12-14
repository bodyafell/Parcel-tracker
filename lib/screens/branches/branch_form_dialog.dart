import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/branch.dart';
import '../../models/parcel.dart';
import '../../state/branch_model.dart';

Future<Branch?> showBranchFormDialog(
  BuildContext context, {
  Carrier initialCarrier = Carrier.novaPoshta,
}) => showDialog<Branch>(
  context: context,
  builder: (_) => _BranchFormDialog(initialCarrier: initialCarrier),
);

class _BranchFormDialog extends StatefulWidget {
  const _BranchFormDialog({required this.initialCarrier});
  final Carrier initialCarrier;

  @override
  State<_BranchFormDialog> createState() => _BranchFormDialogState();
}

class _BranchFormDialogState extends State<_BranchFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _city = TextEditingController(text: 'Львів');
  final _address = TextEditingController();
  final _hours = TextEditingController(text: 'Пн–Пт 09:00–18:00');
  late Carrier _carrier = widget.initialCarrier;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _address.dispose();
    _hours.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final branch = Branch(
      name: _name.text.trim(),
      city: _city.text.trim(),
      address: _address.text.trim(),
      carrier: _carrier,
      hours: _hours.text.trim(),
    );
    final success = await context.read<BranchModel>().add(branch);
    if (!mounted) return;
    setState(() => _saving = false);
    if (success) {
      Navigator.pop(context, branch);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.read<BranchModel>().error ??
                'Не вдалося зберегти відділення.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Нове відділення'),
    content: Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<Carrier>(
              initialValue: _carrier,
              decoration: const InputDecoration(labelText: 'Служба доставки'),
              items: Carrier.values
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                  .toList(),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _carrier = value!),
            ),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Назва відділення'),
              validator: _required,
            ),
            TextFormField(
              controller: _city,
              decoration: const InputDecoration(labelText: 'Місто'),
              validator: _required,
            ),
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(labelText: 'Адреса'),
              validator: _required,
            ),
            TextFormField(
              controller: _hours,
              decoration: const InputDecoration(labelText: 'Графік роботи'),
              validator: _required,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Скасувати'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Додати'),
      ),
    ],
  );

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Заповніть поле' : null;
}
