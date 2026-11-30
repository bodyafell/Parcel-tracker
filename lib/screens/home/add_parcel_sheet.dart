import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/parcel.dart';
import '../../state/parcel_model.dart';

Future<void> showParcelForm(BuildContext context, {Parcel? parcel}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AddParcelSheet(parcel: parcel),
  );
}

class AddParcelSheet extends StatefulWidget {
  const AddParcelSheet({super.key, this.parcel});
  final Parcel? parcel;
  @override
  State<AddParcelSheet> createState() => _AddParcelSheetState();
}

class _AddParcelSheetState extends State<AddParcelSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _tracking;
  late final TextEditingController _destination;
  late Carrier _carrier;
  late ParcelStatus _status;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.parcel?.title);
    _tracking = TextEditingController(text: widget.parcel?.trackingNumber);
    _destination = TextEditingController(text: widget.parcel?.destination);
    _carrier = widget.parcel?.carrier ?? Carrier.novaPoshta;
    _status = widget.parcel?.status ?? ParcelStatus.inTransit;
  }

  @override
  void dispose() {
    _title.dispose();
    _tracking.dispose();
    _destination.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final model = context.read<ParcelModel>();
    final success = await model.save(
      id: widget.parcel?.id,
      title: _title.text,
      trackingNumber: _tracking.text,
      carrier: _carrier,
      status: _status,
      destination: _destination.text,
    );
    if (!mounted) return;
    if (success) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.parcel == null
                ? 'Відправлення додано'
                : 'Відправлення оновлено',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(model.error ?? 'Спробуйте ще раз.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ParcelModel>();
    return PopScope(
      canPop: !model.isBusy,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          16,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.parcel == null
                          ? 'Додати відправлення'
                          : 'Редагувати відправлення',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Закрити',
                    onPressed: model.isBusy
                        ? null
                        : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Трек-номер (ТТН)',
                controller: _tracking,
                prefixIcon: Icons.inventory_2_outlined,
                validator: (value) =>
                    RegExp(r'^[A-Za-z0-9]{8,20}$').hasMatch(value?.trim() ?? '')
                    ? null
                    : 'Від 8 до 20 латинських літер або цифр.',
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Користувацька назва',
                controller: _title,
                validator: (value) =>
                    (value?.trim().isEmpty ?? true) ? 'Введіть назву.' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Carrier>(
                initialValue: _carrier,
                decoration: const InputDecoration(labelText: 'Служба доставки'),
                items: Carrier.values
                    .map(
                      (c) => DropdownMenuItem(value: c, child: Text(c.label)),
                    )
                    .toList(),
                onChanged: model.isBusy
                    ? null
                    : (value) => setState(() => _carrier = value!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ParcelStatus>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Статус'),
                items: ParcelStatus.values
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                    )
                    .toList(),
                onChanged: model.isBusy
                    ? null
                    : (value) => setState(() => _status = value!),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Адреса або відділення',
                controller: _destination,
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                text: 'Зберегти відправлення',
                isLoading: model.isBusy,
                onPressed: model.isBusy ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
