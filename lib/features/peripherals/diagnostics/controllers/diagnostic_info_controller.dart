import 'package:Technoswitch/features/peripherals/shared/controllers/peripheral_mode_controller.dart';
import 'package:Technoswitch/models/adc_domain_values_model.dart';
import 'package:Technoswitch/utils/storage/peripheral_setup_cache.dart';

/// Controller for the read-only Diagnostic (live ADC) bottom sheet.
///
/// Only loads the cached ADC snapshot into the live `BleProcess` notifiers; the
/// View streams everything reactively via `ValueListenableBuilder`. No edit /
/// validate / push / save path, so those hooks are no-ops.
class DiagnosticInfoController extends PeripheralModeController {
  DiagnosticInfoController({
    required super.deviceId,
    required super.refreshTrigger,
  });

  @override
  void initModel() {}

  @override
  void disposeModel() {}

  @override
  Future<Map<String, dynamic>?> loadCache() =>
      PeripheralSetupCache.loadDiagnosticSetup(deviceId);

  @override
  void applyCachedData(Map<String, dynamic> data) {
    if (manager == null) return;
    final senses = manager!.bleProcess.adcSenseValues;
    for (var index = 0; index < AdcValues.labels.length; index++) {
      senses[index].value =
          (data[AdcValues.labels[index]] as num?)?.toDouble() ?? 0;
    }
  }

  @override
  void loadFromManager() {}

  @override
  void pushToManager() {}

  @override
  Future<void> save() async {}

  @override
  bool computeIsValid() => true;

  @override
  void updateValidationErrors() {}
}
