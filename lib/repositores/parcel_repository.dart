import '../models/parcel.dart';

/// Session data for lab 5. A new signed-in session starts with these examples.
class ParcelRepository {
  ParcelRepository({List<Parcel>? initial})
    : _items = List.of(
        initial ??
            [
              Parcel(
                id: 'nike',
                title: 'Нові кросівки Nike',
                trackingNumber: '20450098342751',
                carrier: Carrier.novaPoshta,
                status: ParcelStatus.arrived,
                createdAt: DateTime(2026, 10, 14),
                destination: 'Київ, відділення №12',
              ),
              Parcel(
                id: 'gift',
                title: 'Подарунок для мами',
                trackingNumber: '0503049182741',
                carrier: Carrier.ukrposhta,
                status: ParcelStatus.inTransit,
                createdAt: DateTime(2026, 10, 15),
                destination: 'Львів, відділення 79000',
              ),
              Parcel(
                id: 'case',
                title: 'Чохол для телефону',
                trackingNumber: 'MD78049175320',
                carrier: Carrier.meest,
                status: ParcelStatus.delivered,
                createdAt: DateTime(2026, 10, 12),
                destination: 'Київ, відділення №5',
              ),
            ],
      );
  final List<Parcel> _items;
  Future<List<Parcel>> load() async => List.unmodifiable(_items);
  Future<void> save(Parcel parcel) async {
    final index = _items.indexWhere((item) => item.id == parcel.id);
    if (index < 0) {
      _items.add(parcel);
    } else {
      _items[index] = parcel;
    }
  }

  Future<void> delete(String id) async {
    _items.removeWhere((item) => item.id == id);
  }
}
