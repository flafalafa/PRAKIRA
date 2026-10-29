import 'package:flutter/foundation.dart';
import '../../../../core/errors/failure.dart';
import '../../../predictions/data/models/prediction_model.dart';
import '../../../predictions/data/repositories/prediction_repository.dart';
import '../../../alerts/data/models/alert_model.dart';
import '../../../alerts/data/repositories/alert_repository.dart';

enum AreaDetailStateStatus {
  loading,
  loaded,
  error,
}

class AreaDetailController extends ChangeNotifier {
  final PredictionRepository predictionRepository;
  final AlertRepository alertRepository;

  AreaDetailStateStatus _status = AreaDetailStateStatus.loading;
  AreaDetailStateStatus get status => _status;

  PredictionModel? _currentPrediction;
  PredictionModel? get currentPrediction => _currentPrediction;

  AlertModel? _activeAlert;
  AlertModel? get activeAlert => _activeAlert;

  AppFailure? _error;
  AppFailure? get error => _error;

  AreaDetailController({
    required this.predictionRepository,
    required this.alertRepository,
  });

  Future<void> loadDetails(String areaId) async {
    _status = AreaDetailStateStatus.loading;
    _error = null;
    notifyListeners();

    try {
      final predictionFuture =
          predictionRepository.getCurrentPrediction(areaId);
      final alertFuture =
          alertRepository.getActiveAlert(areaId).catchError((_) => null);

      _currentPrediction = await predictionFuture;
      _activeAlert = await alertFuture;

      _status = AreaDetailStateStatus.loaded;
    } on AppFailure catch (e) {
      _error = e;
      _status = AreaDetailStateStatus.error;
    } catch (e) {
      _error = const UnknownFailure(
          'An unexpected error occurred while loading details',
          'UNKNOWN_ERROR');
      _status = AreaDetailStateStatus.error;
    } finally {
      notifyListeners();
    }
  }
}
