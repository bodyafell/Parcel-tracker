import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/carrier_logo.dart';
import '../../models/branch.dart';
import '../../models/parcel.dart';
import '../../state/branch_model.dart';
import 'branch_form_dialog.dart';

class BranchesScreen extends StatelessWidget {
  const BranchesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<BranchModel>();
    final branches = model.visible;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Відділення'),
        actions: [
          IconButton(
            tooltip: 'Додати відділення',
            onPressed: model.isBusy
                ? null
                : () => showBranchFormDialog(context),
            icon: const Icon(Icons.add_location_alt_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  'Початкові адреси є навчальними прикладами. Перевіряйте адресу та графік у перевізника.',
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: model.setQuery,
                  decoration: const InputDecoration(
                    hintText: 'Місто, адреса або номер відділення',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Carrier>(
                  initialValue: model.carrier,
                  decoration: const InputDecoration(
                    labelText: 'Служба доставки',
                  ),
                  items: [
                    const DropdownMenuItem<Carrier>(
                      value: null,
                      child: Text('Усі служби'),
                    ),
                    ...Carrier.values.map(
                      (c) => DropdownMenuItem(value: c, child: Text(c.label)),
                    ),
                  ],
                  onChanged: model.setCarrier,
                ),
              ],
            ),
          ),
          if (model.isBusy) const LinearProgressIndicator(),
          if (model.error != null)
            TextButton(
              onPressed: model.load,
              child: Text('${model.error} Повторити'),
            ),
          Expanded(
            child: !model.isBusy && branches.isEmpty
                ? const Center(child: Text('Відділень не знайдено'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: branches.length,
                    itemBuilder: (context, index) {
                      final branch = branches[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          leading: CarrierLogo(code: branch.carrier.logoCode),
                          title: Text('${branch.city}, ${branch.name}'),
                          subtitle: Text(
                            '${branch.carrier.label}\n${branch.address}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              settings: const RouteSettings(name: '/branch'),
                              builder: (_) =>
                                  BranchDetailsScreen(branch: branch),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class BranchDetailsScreen extends StatelessWidget {
  const BranchDetailsScreen({super.key, required this.branch});
  final Branch branch;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(branch.name)),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CarrierLogo(code: branch.carrier.logoCode),
                const SizedBox(height: 16),
                Text(
                  branch.carrier.label,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Text('${branch.city}, ${branch.address}'),
                const SizedBox(height: 20),
                const Text('Графік роботи'),
                const SizedBox(height: 8),
                Text(branch.hours),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Навчальний приклад. Перед відвідуванням уточніть дані у перевізника.',
        ),
      ],
    ),
  );
}
