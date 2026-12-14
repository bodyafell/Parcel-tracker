import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/parcel.dart';

/// In-memory mode remains available for tests and previews.
class ParcelRepository {
  ParcelRepository({List<Parcel>? initial})
    : _items = List.of(initial ?? _demoItems),
      _collection = null;

  ParcelRepository.firestore({
    FirebaseFirestore? firestore,
    required String userId,
  }) : _items = null,
       _collection = (firestore ?? FirebaseFirestore.instance)
           .collection('users')
           .doc(userId)
           .collection('parcels');

  static final List<Parcel> _demoItems = [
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
  ];

  final List<Parcel>? _items;
  final CollectionReference<Map<String, dynamic>>? _collection;

  Future<List<Parcel>> load() async {
    final collection = _collection;
    if (collection == null) return List.unmodifiable(_items!);

    final snapshot = await collection.get();
    return snapshot.docs.map(_fromDocument).toList(growable: false);
  }

  Future<void> save(Parcel parcel) async {
    final collection = _collection;
    if (collection == null) {
      final items = _items!;
      final index = items.indexWhere((item) => item.id == parcel.id);
      if (index < 0) {
        items.add(parcel);
      } else {
        items[index] = parcel;
      }
      return;
    }

    // Firestore applies the write to its local cache immediately and syncs it
    // to the server when a connection is available. Do not hold up the UI
    // while waiting for that server acknowledgement.
    final write = collection.doc(parcel.id).set(_toDocument(parcel));
    unawaited(
      write.catchError((Object error, StackTrace stackTrace) {
        debugPrint('Parcel sync failed: $error');
      }),
    );
  }

  Future<void> delete(String id) async {
    final collection = _collection;
    if (collection == null) {
      _items!.removeWhere((item) => item.id == id);
      return;
    }

    final write = collection.doc(id).delete();
    unawaited(
      write.catchError((Object error, StackTrace stackTrace) {
        debugPrint('Parcel delete sync failed: $error');
      }),
    );
  }

  Parcel _fromDocument(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();
    final storedDate = data['createdAt'];
    final createdAt = storedDate is Timestamp
        ? storedDate.toDate()
        : DateTime.parse(storedDate as String);

    return Parcel(
      id: document.id,
      title: data['title'] as String,
      trackingNumber: data['trackingNumber'] as String,
      carrier: Carrier.values.byName(data['carrier'] as String),
      status: ParcelStatus.values.byName(data['status'] as String),
      createdAt: createdAt,
      destination: data['destination'] as String? ?? '',
    );
  }

  Map<String, Object> _toDocument(Parcel parcel) => {
    'title': parcel.title,
    'trackingNumber': parcel.trackingNumber,
    'carrier': parcel.carrier.name,
    'status': parcel.status.name,
    'createdAt': Timestamp.fromDate(parcel.createdAt),
    'destination': parcel.destination,
  };
}
