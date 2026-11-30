import '../models/branch.dart';
import '../models/parcel.dart';

class BranchRepository {
  Future<List<Branch>> load() async => const [
    Branch(
      name: 'Відділення №12',
      city: 'Київ',
      address: 'вул. Хрещатик, 15',
      carrier: Carrier.novaPoshta,
      hours: 'Пн–Пт 09:00–19:00, Сб–Нд 10:00–17:00',
    ),
    Branch(
      name: 'Відділення 79000',
      city: 'Львів',
      address: 'вул. Словацького, 1',
      carrier: Carrier.ukrposhta,
      hours: 'Пн–Пт 09:00–18:00, Сб 09:00–14:00',
    ),
    Branch(
      name: 'Відділення №5',
      city: 'Київ',
      address: 'вул. Велика Васильківська, 20',
      carrier: Carrier.meest,
      hours: 'Пн–Сб 09:00–18:00',
    ),
  ];
}
