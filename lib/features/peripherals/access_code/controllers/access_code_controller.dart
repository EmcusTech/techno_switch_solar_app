import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:Technoswitch/ble/controller/ble_log_controller.dart';
import 'package:Technoswitch/config/ble/panel_access_lvl_setup_payload_debug.dart';
import 'package:Technoswitch/config/ui/access_config_options.dart';
import 'package:Technoswitch/config/ui/access_config_ui_bridge.dart';
import 'package:Technoswitch/features/peripherals/shared/controllers/peripheral_mode_controller.dart';
import 'package:Technoswitch/models/access_code_mode_model.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/peripherals/defaults/access_code_defaults.dart';
import 'package:Technoswitch/utils/panel_config/panel_config_cache_sync.dart';
import 'package:Technoswitch/utils/storage/peripheral_setup_cache.dart';

/// Controller for the Access Codes bottom sheet.
///
/// Access codes are stored as a list of [AccessCodeSetupData] in the
/// `BleManager`. Unlike the standard peripheral sheets there is no
/// `PanelConfigCacheSync` save on apply: the View pushes the edited slot back
/// into the manager list and calls `onApply`. Duplicate detection is exposed as
/// a decision (the dialog stays in the View).
class AccessCodeController extends PeripheralModeController {
  AccessCodeController({
    required super.deviceId,
    required super.refreshTrigger,
  });

  List<String> get accessLevelNames => AccessConfigOptions.accessLevelNames;

  final TextEditingController accessLevelController = TextEditingController();
  final TextEditingController accessCodeController = TextEditingController();

  int selectedCode = 1;
  bool isAccessCodeEnabled = true;
  String accessLevelName = StringConstants.notUsed;

  void _onListChanged() => loadFromManager();

  @override
  void initModel() {}

  @override
  void disposeModel() {
    manager?.accessCodeSetupDataList.removeListener(_onListChanged);
    accessLevelController.dispose();
    accessCodeController.dispose();
  }

  /// List-based load: hydrate the manager list from cache, then read the
  /// selected slot. Mirrors the original `_loadData`.
  @override
  Future<void> loadData() async {
    if (Get.isRegistered<BleLogController>()) {
      manager = Get.find<BleLogController>().bleManager;
      manager?.accessCodeSetupDataList.addListener(_onListChanged);
    }
    final cached = await PeripheralSetupCache.loadAccessCodeSetup(deviceId);
    if (loadAbandoned) return;
    if (cached != null && cached.isNotEmpty) {
      final list =
          cached.map((e) => AccessConfigUiBridge.fromCacheMap(e)).toList();
      while (list.length < 8) {
        list.add(AccessCodeDefaults.slot(list.length));
      }
      manager?.accessCodeSetupDataList.value = list;
    }
    loadFromManager();
    markReadyToPersist();
  }

  @override
  Future<Map<String, dynamic>?> loadCache() async => null;

  @override
  void applyCachedData(Map<String, dynamic> data) {}

  @override
  void loadFromManager() {
    if (!Get.isRegistered<BleLogController>()) return;
    manager = Get.find<BleLogController>().bleManager;

    final index = selectedCode - 1;
    if (index < 0 || index >= manager!.accessCodeSetupDataList.value.length) {
      return;
    }

    final data = manager!.accessCodeSetupDataList.value[index];

    accessLevelController.text = data.accessLevel.toString();
    accessLevelName =
        accessLevelNames.contains(data.accessLevelName)
            ? data.accessLevelName
            : (data.accessLevel >= 0 &&
                data.accessLevel < accessLevelNames.length)
            ? accessLevelNames[data.accessLevel]
            : accessLevelNames.first;
    accessCodeController.text = data.accessCode;
    refreshUi();
  }

  @override
  void pushToManager() {
    if (manager == null) return;
    final index = selectedCode - 1;
    if (index < 0 || index >= manager!.accessCodeSetupDataList.value.length) {
      return;
    }

    final existing = manager!.accessCodeSetupDataList.value[index];
    final levelIndex = AccessConfigOptions.accessLevelIndex(accessLevelName);

    final updated = existing.copyWith(
      accessCodeNo: selectedCode,
      accessLevel: levelIndex,
      accessLevelName: accessLevelName,
      accessCode: accessCodeController.text,
    );

    final list = List<AccessCodeSetupData>.from(
      manager!.accessCodeSetupDataList.value,
    );
    list[index] = updated;
    manager!.accessCodeSetupDataList.value = list;

    if (kDebugMode) {
      PanelAccessLvlSetupPayloadDebug.printApplyFrame(manager!, selectedCode);
    }
  }

  @override
  Future<void> save() => PanelConfigCacheSync.saveAccessCode(
    manager!,
    deviceId,
    refreshTrigger,
  );

  @override
  bool computeIsValid() {
    if (accessLevelName == accessLevelNames.first) {
      return true;
    }
    final code = int.tryParse(accessCodeController.text);
    if (code == null || code < 1 || code > 99999999) return false;
    return true;
  }

  @override
  void updateValidationErrors() {}

  // ---- Decisions (View handles the dialog) ----

  /// Returns the 1-based slot that already holds the entered code, or null when
  /// there is no duplicate.
  int? findDuplicateAccessCodeSlot() {
    if (manager == null) return null;
    if (accessLevelName == accessLevelNames.first) return null;

    final enteredCode = int.tryParse(accessCodeController.text.trim());
    if (enteredCode == null) return null;

    final currentIndex = selectedCode - 1;
    final list = manager!.accessCodeSetupDataList.value;

    for (var i = 0; i < list.length; i++) {
      if (i == currentIndex) continue;

      final other = list[i];
      if (other.accessLevelName == accessLevelNames.first) continue;

      final otherCode = int.tryParse(other.accessCode.trim());
      if (otherCode == null) continue;

      if (otherCode == enteredCode) {
        return i + 1;
      }
    }

    return null;
  }

  // ---- UI intents ----

  void setAccessLevelName(String v) {
    accessLevelName = v;
    final index = AccessConfigOptions.accessLevelIndex(v);
    accessLevelController.text = index.toString();
    if (v == accessLevelNames.first) {
      isAccessCodeEnabled = false;
      accessCodeController.clear();
    } else {
      isAccessCodeEnabled = true;
    }
    refreshUi();
  }

  void onAccessCodeChanged() => refreshUi();

  void selectCode(int number) {
    pushToManager();
    selectedCode = number;
    loadFromManager();
  }
}
