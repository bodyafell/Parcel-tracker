import '../repositores/settings_repository.dart';
import 'operation_model.dart';

class SettingsModel extends OperationModel {
  SettingsModel(this._repository) : isDark = _repository.isDark;
  final SettingsRepository _repository;
  bool isDark;
  Future<bool> setDark(bool value) => execute(() async {
    try {
      await _repository.saveDarkTheme(value);
      isDark = value;
    } catch (_) {
      throw const ValidationException(
        'Не вдалося зберегти тему. Спробуйте ще раз.',
      );
    }
  });
}
