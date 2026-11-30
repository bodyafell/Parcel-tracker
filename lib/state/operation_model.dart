import 'package:flutter/foundation.dart';

import '../repositores/auth_repository.dart';

abstract class OperationModel extends ChangeNotifier {
  bool isBusy = false;
  String? error;
  bool _disposed = false;

  void changed() {
    if (!_disposed) notifyListeners();
  }

  Future<bool> execute(Future<void> Function() action) async {
    if (isBusy || _disposed) return false;
    isBusy = true;
    error = null;
    changed();
    try {
      await action();
      return true;
    } catch (exception) {
      error = exception is ValidationException
          ? exception.message
          : AuthRepository.userMessage(exception);
      return false;
    } finally {
      isBusy = false;
      changed();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class ValidationException implements Exception {
  const ValidationException(this.message);
  final String message;
}
