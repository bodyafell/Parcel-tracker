import 'parcel.dart';

class Branch {
  const Branch({
    required this.name,
    required this.city,
    required this.address,
    required this.carrier,
    required this.hours,
  });
  final String name;
  final String city;
  final String address;
  final Carrier carrier;
  final String hours;
}
