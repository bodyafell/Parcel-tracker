import '../models/branch.dart';
import '../models/parcel.dart';
import '../repositores/branch_repository.dart';
import 'operation_model.dart';

class BranchModel extends OperationModel {
  BranchModel(this._repository);
  final BranchRepository _repository;
  List<Branch> _items = [];
  String query = '';
  Carrier? carrier;
  List<Branch> get visible {
    final search = query.trim().toLowerCase();
    return _items
        .where(
          (b) =>
              (carrier == null || carrier == b.carrier) &&
              '${b.name} ${b.city} ${b.address}'.toLowerCase().contains(search),
        )
        .toList();
  }

  List<Branch> get all => List.unmodifiable(_items);
  List<Branch> forCarrier(Carrier value) =>
      _items.where((branch) => branch.carrier == value).toList();

  void setQuery(String value) {
    query = value;
    changed();
  }

  void setCarrier(Carrier? value) {
    carrier = value;
    changed();
  }

  Future<bool> load() => execute(() async {
    _items = await _repository.load();
  });

  Future<bool> add(Branch branch) => execute(() async {
    await _repository.add(branch);
    _items = await _repository.load();
  });
}
