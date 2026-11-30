enum Carrier {
  novaPoshta('Нова Пошта', 'NP'),
  ukrposhta('Укрпошта', 'UP'),
  meest('Meest Пошта', 'MEEST');

  const Carrier(this.label, this.logoCode);
  final String label;
  final String logoCode;
}

enum ParcelStatus {
  inTransit('В дорозі'),
  arrived('Готово до видачі'),
  delivered('Доставлено');

  const ParcelStatus(this.label);
  final String label;
}

class Parcel {
  const Parcel({
    required this.id,
    required this.title,
    required this.trackingNumber,
    required this.carrier,
    required this.status,
    required this.createdAt,
    this.destination = '',
  });
  final String id;
  final String title;
  final String trackingNumber;
  final Carrier carrier;
  final ParcelStatus status;
  final DateTime createdAt;
  final String destination;
  String get dateText =>
      '${createdAt.day.toString().padLeft(2, '0')}.'
      '${createdAt.month.toString().padLeft(2, '0')}.${createdAt.year}';
}
