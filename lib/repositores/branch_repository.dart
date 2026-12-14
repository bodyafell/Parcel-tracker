import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/branch.dart';
import '../models/parcel.dart';

/// The built-in branches are illustrative demo entries, not live carrier data.
/// User-created branches are kept in their account's Firestore subcollection.
class BranchRepository {
  BranchRepository() : _collection = null, _localItems = [];

  BranchRepository.firestore({
    FirebaseFirestore? firestore,
    required String userId,
  }) : _collection = (firestore ?? FirebaseFirestore.instance)
           .collection('users')
           .doc(userId)
           .collection('branches'),
       _localItems = [];

  final CollectionReference<Map<String, dynamic>>? _collection;
  final List<Branch> _localItems;

  static const _streets = [
    'просп. Свободи',
    'вул. Городоцька',
    'вул. Шевченка',
    'вул. Зелена',
    'вул. Наукова',
    'вул. Стрийська',
    'вул. Личаківська',
    'вул. Кульпарківська',
    'вул. Богдана Хмельницького',
    'вул. Володимира Великого',
  ];

  static final List<Branch> demoBranches = List.generate(30, (index) {
    final carrier = Carrier.values[index ~/ 10];
    final number = index % 10 + 1;
    final street = _streets[(index + (index ~/ 10) * 3) % _streets.length];
    return Branch(
      id: 'demo_${carrier.name}_$number',
      name: 'Відділення №$number',
      city: 'Львів',
      address: '$street, ${10 + index * 3}',
      carrier: carrier,
      hours: 'Пн–Пт 09:00–18:00, Сб 10:00–15:00',
    );
  });

  Future<List<Branch>> load() async {
    final collection = _collection;
    if (collection == null) return [...demoBranches, ..._localItems];
    final snapshot = await collection.get();
    return [...demoBranches, ...snapshot.docs.map(_fromDocument)];
  }

  Future<void> add(Branch branch) async {
    final collection = _collection;
    if (collection == null) {
      _localItems.add(branch);
      return;
    }
    final ref = collection.doc();
    await ref.set(_toDocument(branch));
  }

  Branch _fromDocument(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return Branch(
      id: doc.id,
      name: data['name'] as String,
      city: data['city'] as String,
      address: data['address'] as String,
      carrier: Carrier.values.byName(data['carrier'] as String),
      hours: data['hours'] as String,
    );
  }

  Map<String, Object> _toDocument(Branch branch) => {
    'name': branch.name,
    'city': branch.city,
    'address': branch.address,
    'carrier': branch.carrier.name,
    'hours': branch.hours,
  };
}
