import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/carrier_logo.dart';
import '../../state/parcel_model.dart';
import 'add_parcel_sheet.dart';

class ParcelDetailsScreen extends StatelessWidget {
  const ParcelDetailsScreen({super.key, required this.parcelId});
  final String parcelId;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити відправлення?'),
        content: const Text('Відправлення зникне зі списку.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final model = context.read<ParcelModel>();
    final success = await model.delete(parcelId);
    if (!context.mounted) return;
    if (success) {
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(model.error!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ParcelModel>();
    final parcel = model.byId(parcelId);
    return Scaffold(
      appBar: AppBar(title: const Text('Деталі відправлення')),
      body: parcel == null
          ? const Center(child: Text('Відправлення більше не існує'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CarrierLogo(code: parcel.carrier.logoCode),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    parcel.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                  ),
                                  Text(parcel.trackingNumber),
                                  Text(parcel.carrier.label),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 32),
                        const Text('ПОТОЧНИЙ СТАТУС'),
                        const SizedBox(height: 8),
                        Text(
                          parcel.status.label,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                        const SizedBox(height: 20),
                        const Text('Адреса доставки'),
                        Text(
                          parcel.destination.isEmpty
                              ? 'Не вказано'
                              : parcel.destination,
                        ),
                        const SizedBox(height: 20),
                        Text('Додано: ${parcel.dateText}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: model.isBusy
                      ? null
                      : () => showParcelForm(context, parcel: parcel),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Редагувати'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: model.isBusy ? null : () => _delete(context),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Видалити'),
                ),
                if (model.isBusy) const LinearProgressIndicator(),
              ],
            ),
    );
  }
}
