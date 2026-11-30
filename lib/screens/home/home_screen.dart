import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/carrier_logo.dart';
import '../../models/parcel.dart';
import '../../state/parcel_model.dart';
import '../../state/profile_model.dart';
import 'add_parcel_sheet.dart';
import 'parcel_details_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onProfile});
  final VoidCallback? onProfile;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ParcelModel>();
    final profile = context.watch<ProfileModel>();
    final items = model.visible;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мої відправлення'),
        actions: [
          IconButton(
            tooltip: 'Профіль',
            onPressed: onProfile,
            icon: CircleAvatar(child: Text(profile.initials)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: model.load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  children: [
                    TextFormField(
                      initialValue: model.query,
                      onChanged: model.setQuery,
                      decoration: const InputDecoration(
                        hintText: 'Назва або трек-номер',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filter(model, null, 'Усі'),
                          _filter(model, ParcelStatus.inTransit, 'В дорозі'),
                          _filter(model, ParcelStatus.arrived, 'Прибули'),
                          _filter(model, ParcelStatus.delivered, 'Архів'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<ParcelSort>(
                      initialValue: model.sort,
                      decoration: const InputDecoration(
                        labelText: 'Сортування',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: ParcelSort.newest,
                          child: Text('Спочатку нові'),
                        ),
                        DropdownMenuItem(
                          value: ParcelSort.oldest,
                          child: Text('Спочатку давні'),
                        ),
                        DropdownMenuItem(
                          value: ParcelSort.title,
                          child: Text('За назвою'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) model.setSort(value);
                      },
                    ),
                    if (model.isBusy)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: LinearProgressIndicator(),
                      ),
                    if (model.error != null)
                      TextButton(
                        onPressed: model.load,
                        child: Text('${model.error} Повторити'),
                      ),
                  ],
                ),
              ),
            ),
            if (items.isEmpty && !model.isBusy)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    model.items.isEmpty
                        ? 'Додайте своє перше відправлення'
                        : 'За цим запитом відправлень немає',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                sliver: SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) =>
                      _ParcelCard(parcel: items[index]),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Додати відправлення',
        backgroundColor: AppColors.primaryLime,
        foregroundColor: Colors.black,
        onPressed: () => showParcelForm(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _filter(ParcelModel model, ParcelStatus? status, String label) =>
      Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text('$label (${model.count(status)})'),
          selected: model.filter == status,
          onSelected: (_) => model.setFilter(status),
        ),
      );
}

class _ParcelCard extends StatelessWidget {
  const _ParcelCard({required this.parcel});
  final Parcel parcel;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 14),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/parcel'),
          builder: (_) => ParcelDetailsScreen(parcelId: parcel.id),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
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
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(parcel.trackingNumber),
                      Text(
                        parcel.carrier.label,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    parcel.status.label,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Icon(Icons.calendar_today_outlined, size: 14),
                const SizedBox(width: 6),
                Text(parcel.dateText),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
