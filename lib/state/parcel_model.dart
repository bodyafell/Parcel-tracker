import '../models/parcel.dart';
import '../repositores/parcel_repository.dart';
import 'operation_model.dart';

enum ParcelSort { newest, oldest, title }

class ParcelModel extends OperationModel {
  ParcelModel(this._repository);
  final ParcelRepository _repository;
  List<Parcel> _items = [];
  ParcelStatus? filter;
  ParcelSort sort = ParcelSort.newest;
  String query = '';
  int _sequence = 0;
  List<Parcel> get items => List.unmodifiable(_items);
  List<Parcel> get visible {
    final search = query.trim().toLowerCase();
    final result = _items
        .where(
          (p) =>
              (filter == null || p.status == filter) &&
              (p.title.toLowerCase().contains(search) ||
                  p.trackingNumber.toLowerCase().contains(search)),
        )
        .toList();
    result.sort(
      (a, b) => switch (sort) {
        ParcelSort.newest => b.createdAt.compareTo(a.createdAt),
        ParcelSort.oldest => a.createdAt.compareTo(b.createdAt),
        ParcelSort.title => a.title.toLowerCase().compareTo(
          b.title.toLowerCase(),
        ),
      },
    );
    return result;
  }

  int count(ParcelStatus? status) => status == null
      ? _items.length
      : _items.where((p) => p.status == status).length;
  Parcel? byId(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  void setQuery(String value) {
    query = value;
    changed();
  }

  void setFilter(ParcelStatus? value) {
    filter = value;
    changed();
  }

  void setSort(ParcelSort value) {
    sort = value;
    changed();
  }

  Future<bool> load() => execute(() async {
    _items = await _repository.load();
  });
  Future<bool> save({
    String? id,
    required String title,
    required String trackingNumber,
    required Carrier carrier,
    required ParcelStatus status,
    required String destination,
  }) => execute(() async {
    final tracking = trackingNumber.trim().toUpperCase();
    if (title.trim().isEmpty ||
        !RegExp(r'^[A-Z0-9]{8,20}$').hasMatch(tracking)) {
      throw const ValidationException(
        'Введіть назву та трек-номер із 8–20 латинських літер або цифр.',
      );
    }
    if (_items.any(
      (p) => p.id != id && p.carrier == carrier && p.trackingNumber == tracking,
    )) {
      throw const ValidationException(
        'Відправлення з таким трек-номером уже існує.',
      );
    }
    final original = id == null ? null : byId(id);
    if (id != null && original == null) {
      throw const ValidationException('Відправлення більше не існує.');
    }
    final parcel = Parcel(
      id: id ?? '${DateTime.now().microsecondsSinceEpoch}-${_sequence++}',
      title: title.trim(),
      trackingNumber: tracking,
      carrier: carrier,
      status: status,
      destination: destination.trim(),
      createdAt: original?.createdAt ?? DateTime.now(),
    );
    await _repository.save(parcel);
    final index = _items.indexWhere((item) => item.id == parcel.id);
    if (index < 0) {
      _items = [..._items, parcel];
    } else {
      _items = [..._items]..[index] = parcel;
    }
  });
  Future<bool> delete(String id) => execute(() async {
    await _repository.delete(id);
    _items = _items.where((item) => item.id != id).toList();
  });
}
