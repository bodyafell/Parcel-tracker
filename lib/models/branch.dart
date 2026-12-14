import 'parcel.dart';

class Branch {
  const Branch({
    required this.name,
    required this.city,
    required this.address,
    required this.carrier,
    required this.hours,
    this.id = '',
  });
  final String id;
  final String name;
  final String city;
  final String address;
  final Carrier carrier;
  final String hours;

  String get selectionLabel => '$name — $address';
}
