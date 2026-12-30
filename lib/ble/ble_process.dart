import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:Technoswitch/ble/controller/ble_log_controller.dart';
import 'package:Technoswitch/ble/ts_frame.dart';
import 'package:Technoswitch/models/access_code_mode_model.dart';
import 'package:Technoswitch/models/adc_domain_values_model.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/config/ble/ext_out_setup_payload.dart';
import 'package:Technoswitch/config/ble/module_id_payload.dart';
import 'package:Technoswitch/config/structs/module_id_data_def.dart';
import 'package:Technoswitch/config/ble/input_setup_payload.dart';
import 'package:Technoswitch/config/ble/input_setup_payload_debug.dart';
import 'package:Technoswitch/config/ble/panel_access_lvl_setup_payload.dart';
import 'package:Technoswitch/config/ble/panel_properties_setup_payload.dart';
import 'package:Technoswitch/config/ble/panel_properties_setup_payload_debug.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/config/ble/relay_setup_payload.dart';
import 'package:Technoswitch/config/ble/sounder_setup_payload.dart';
import 'package:Technoswitch/config/ble/sounder_setup_payload_debug.dart';
import 'package:Technoswitch/config/ble/system_config_crc_store.dart';
import 'package:Technoswitch/config/ble/system_config_payload.dart';
import 'package:Technoswitch/config/ble/system_config_payload_debug.dart';
import 'package:Technoswitch/config/structs/system_config_def.dart';
import 'package:Technoswitch/config/ble/zone_setup_payload.dart';
import 'package:Technoswitch/utils/peripherals/defaults/access_code_defaults.dart';
import 'package:Technoswitch/utils/peripherals/defaults/general_module_defaults.dart';
import 'package:Technoswitch/utils/peripherals/defaults/panel_info_defaults.dart';
import 'package:Technoswitch/utils/peripherals/defaults/service_due_defaults.dart';
import 'package:Technoswitch/utils/peripherals/defaults/zone_defaults.dart';
import 'package:Technoswitch/utils/peripherals/defaults/sounder_defaults.dart';
import 'package:Technoswitch/utils/peripherals/defaults/input_defaults.dart';
import 'package:Technoswitch/utils/peripherals/defaults/relay_defaults.dart';
import 'package:Technoswitch/utils/peripherals/defaults/ext_out_defaults.dart';
import 'package:Technoswitch/utils/peripherals/defaults/l_bus_defaults.dart';
import 'package:Technoswitch/utils/constants/ble/ble_name_utils.dart';
import 'package:Technoswitch/utils/storage/peripheral_setup_cache.dart';
import 'package:Technoswitch/ble/ble_session_idle_policy.dart';
import 'ble_manager.dart';
import 'ble_frame.dart';
import 'event_log_record.dart';
import '../models/ble/firmware/firmware_packet_model.dart';
import '../utils/ble/firmware_packet_service.dart';
import '../models/log_model.dart';
import '../models/new_event_log_progress.dart';
import '../models/l_bus_setup_data_model.dart';
import '../utils/constants/event_constants.dart';
import '../utils/adc_parser.dart';
import '../utils/logger.dart' as logger;
import '../utils/timestamp_converter.dart';

enum NewEventLogPhase { idle, waitStart, waitFetch }

enum LiveEventPhase { idle, waitStartAck, listening }

class BleProcess {
  final BleManager bleManager;
  Timer? _rxTimeoutTimer;
  Timer? _otherPacketsRxTimeoutTimer;
  Timer? _operationDeadlineTimer;
  Timer? _accessKeyPollDeadlineTimer;
  DateTime? _accessKeyPollStartedAt;

  static const Duration bleOperationDeadlineDuration = Duration(seconds: 10);

  static const Duration firmwareUpgradeResponseTimeout = Duration(minutes: 10);

  static const Duration accessKeyPollTimeoutDuration = Duration(seconds: 15);

  static const Duration _eventLogFetchPacketTimeout = Duration(seconds: 2);

  static const int _maxEventLogFetchPacketRetries = 3;

  int checkForNetworkPacketRsp = 0;
  int checkForCtrlCmdRsp = 0;
  int checkForExtCmdFetchRes = 0;
  int checkForExtCmdApplyRes = 0;
  int checkDipSetCmdRsp = 0;
  int checkForAccessKeyCmdRsp = 0;
  int checkForInputSetupFetchRes = 0;
  int checkForInputSetupApplyRes = 0;
  int checkForRelaySetupFetchRes = 0;
  int checkForRelaySetupApplyRes = 0;
  int relaySetupFetchCommandStep = 0;
  int relaySetupApplyCommandStep = 0;
  int checkForZoneSetupFetchRes = 0;
  int checkForZoneSetupApplyRes = 0;
  int zoneSetupFetchCommandStep = 0;
  int zoneSetupApplyCommandStep = 0;
  int checkForRadioSetupFetchRes = 0;
  int checkForRadioSetupApplyRes = 0;
  int checkForModuleSetupFetchRes = 0;
  int checkForLBusSetupFetchRes = 0;
  int lBusSetupFetchCommandStep = 0;
  int lBusSetupDataFetchCommandStep = 0;
  int checkForLBusSetupApplyRes = 0;
  int lBusSetupApplyCommandStep = 0;
  int checkForSounderSetupFetchRes = 0;
  int checkForSounderSetupApplyRes = 0;
  int checkForPanelDateTimeApplyRes = 0;
  int checkForSystemConfigFetchRes = 0;
  int checkForSystemConfigApplyRes = 0;
  bool systemConfigWaitingForInfo = false;
  int systemConfigChunkCount = 0;
  int systemConfigTotalSize = 0;
  int systemConfigSequence = 0;
  int systemConfigExpectedChunkSize = 0;
  int systemConfigChunkBytes = 0;
  int systemConfigFilled = 0;
  Uint8List systemConfigAssembly = Uint8List(0);
  List<Uint8List> systemConfigPushChunks = <Uint8List>[];
  bool systemConfigApplyEndSent = false;
  bool systemConfigPreviewOnly = false;
  Uint8List? previewSystemConfigBytes;
  SystemConfigDef? retainedSystemConfig;

  /// Exact packed image last saved or downloaded. Partial transfers splice
  /// one section into this and recompute the CRC.
  Uint8List? retainedSystemConfigBytes;

  Future<void> _systemConfigCrcTail = Future<void>.value();
  int sounderSetupFetchRelayCommandStep = 0;
  int sounderSetupFetchZoneCommandStep = 1;
  int sounderSetupFetchExtOutCommandStep = 1;
  int sounderSetupApplyRelayCommandStep = 0;
  int sounderSetupApplyGeneralCommandStep = 0;
  int sounderSetupApplyZoneCommandStep = 0;
  int sounderSetupApplyExtOutCommandStep = 0;
  int checkForServiceDueFetchRes = 0;
  int checkForServiceDueApplyRes = 0;
  int checkForAccessCodeSetupFetchRes = 0;
  int accessCodeSetupFetchCommandStep = 0;
  int checkForAccessCodeSetupApplyRes = 0;
  int accessCodeSetupApplyCommandStep = 0;
  int checkForPanelInfoSetupFetchRes = 0;
  int checkForPanelInfoSetupApplyRes = 0;
  int panelInfoSetupApplyCommandStep = 0;
  int checkForGeneralModuleSetupFetchRes = 0;
  int checkForGeneralModuleSetupApplyRes = 0;
  int checkForPanelPropertiesFetchRes = 0;
  int checkForPanelPropertiesApplyRes = 0;
  int generalModuleSetupApplyCommandStep = 0;
  int checkForLiveEventsRetrievalRes = 0;
  LiveEventPhase liveEventPhase = LiveEventPhase.idle;
  int liveEventPaneToken = 0;
  bool get liveEventSessionOpen => liveEventPhase != LiveEventPhase.idle;
  final ValueNotifier<bool> liveEventRunning = ValueNotifier<bool>(false);
  Timer? _liveEventStartTimer;
  Timer? _liveEventDemoTimer;
  bool _liveEventDemo = false;
  int _liveEventDemoIndex = 0;
  Future<void>? _liveEventStopInFlight;
  int _liveEventGeneration = 0;
  Future<void> _liveEventWrites = Future<void>.value();
  int checkForAdcSetupFetchRes = 0;
  int validEventLogNum = 0;
  int read1000Logs = 0;
  bool logRetreivalEnded = false;

  NewEventLogPhase newEventLogPhase = NewEventLogPhase.idle;
  int _bulkTransferKind = 2;
  int newEventLogCount = 0;
  void Function(List<LogModel> logs)? onNewEventLogsReady;
  Timer? _newEventLogTimer;
  Timer? _newEventLogPacketTimer;
  int _newEventLogSequence = 1;
  int _newEventLogRemaining = 0;
  int _newEventLogPacketCapacity = 0;
  int _newEventLogFetchCount = 0;
  int _newEventLogEmptyReplies = 0;
  int _newEventLogPacketRetries = 0;
  bool _newEventLogFetchOutstanding = false;
  DateTime? _newEventLogFetchSentAt;
  int _newEventLogNoticeId = 0;
  String? _newEventLogNotice;
  DateTime? _newEventLogStartedAt;
  bool _newEventLogFinishing = false;
  final List<LogModel> newEventLogsReceived = <LogModel>[];
  final List<Uint8List> _newEventLogRawRecords = <Uint8List>[];
  final ValueNotifier<NewEventLogProgress> newEventLogProgress =
      ValueNotifier<NewEventLogProgress>(NewEventLogProgress.initial);
  List<FirmwarePacket> _firmwarePackets = const <FirmwarePacket>[];
  Uint8List? _firmwareImageBytes;
  int _firmwarePacketIndex = 0;
  DateTime? _firmwareChunkWrittenAt;
  DateTime? _firmwareChunkGapStartedAt;
  Completer<void>? _firmwareUpgradeCompleter;
  void Function(int sent, int total)? _firmwareProgress;
  Completer<void>? _firmwareCompleteCompleter;
  Timer? _firmwareCompleteTimer;
  Completer<int>? _ledTestCompleter;
  Timer? _ledTestTimer;
  int _engineeringTestCategory = 0;
  int _engineeringTestTarget = 0;
  bool _acceptInvalidKey = false;
  int? _engineeringMajorPending;
  Timer? _engineeringMajorTimer;
  Completer<int>? _engineeringMajorCompleter;

  DateTime? logStartingTime;
  DateTime? logEndTime;

  bool _isStateMachineRunning = false;
  bool _restartRequested = false;

  bool isOtaCompleted = false;

  static const int maxRxRetries = 3;
  int rxTimeoutRetryCount = 0;
  int nackRetryCount = 0;
  static const int maxNetworkFlowRestarts = 3;
  int networkFlowRestartCount = 0;
  bool _networkFlowFailureHandling = false;
  final ValueNotifier<String?> communicationFailureMessage =
      ValueNotifier<String?>(null);

  void clearCommunicationFailure() {
    final hadMessage = communicationFailureMessage.value;
    communicationFailureMessage.value = null;
    if (hadMessage != null && processDesc.value == hadMessage) {
      processDesc.value = '';
    }
    isAccessKeyValid.value = null;
    maxOtherPacketsRetriesReached.value = false;
    resetNetworkFlowRestartCount();
  }

  void publishCommunicationFailure(String message) {
    communicationFailureMessage.value = message;
    processDesc.value = message;
    isAccessKeyValid.value = false;
    maxOtherPacketsRetriesReached.value = true;
    isSessionAccessCodeValidationOnly = false;
  }

  void resetNetworkFlowRestartCount() {
    networkFlowRestartCount = 0;
    maxOtherPacketsRetriesReached.value = false;
  }

  final ValueNotifier<int> validEventLogCount = ValueNotifier<int>(0);

  final ValueNotifier<int> read1000LogsCount = ValueNotifier<int>(0);

  final ValueNotifier<List<LogModel>> validEventLogs =
      ValueNotifier<List<LogModel>>([]);

  final ValueNotifier<bool> isValidLogRecieved = ValueNotifier<bool>(false);

  final ValueNotifier<String> processDesc = ValueNotifier<String>("");

  final ValueNotifier<String> panelName = ValueNotifier<String>("");

  final ValueNotifier<String> connectedDeviceId = ValueNotifier<String>("");

  final ValueNotifier<bool> maxBleConnectionRetriesReached =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> maxOtherPacketsRetriesReached = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool?> isAccessKeyValid = ValueNotifier<bool?>(null);

  final ValueNotifier<String> accessKey = ValueNotifier<String>("");

  final ValueNotifier<int> accessKeyLength = ValueNotifier<int>(0);

  final ValueNotifier<bool> sessionAccessCodeReady = ValueNotifier<bool>(false);

  /// Panel access level from the last accepted code. `0` until a reply says 2, 3, or 4.
  final ValueNotifier<int> sessionAccessLevel = ValueNotifier<int>(0);

  bool isSessionAccessCodeValidationOnly = false;

  void clearSessionAccessCode() {
    sessionAccessCodeReady.value = false;
    sessionAccessLevel.value = 0;
    accessKey.value = "";
    accessKeyLength.value = 0;
    isAccessKeyValid.value = null;
    processDesc.value = "";
  }

  void clearPeripheralApplyDoneFlags() {
    isExtOutApplyDone.value = false;
    isInputSetupApplyDone.value = false;
    isRelaySetupApplyDone.value = false;
    isZoneSetupApplyDone.value = false;
    isRadioSetupApplyDone.value = false;
    isLBusSetupApplyDone.value = false;
    isSounderSetupApplyDone.value = false;
    isSystemConfigApplyDone.value = false;
    isSystemConfigFetchDone.value = false;
    isServiceDueApplyDone.value = false;
    isAccessCodeSetupApplyDone.value = false;
    isPanelInfoSetupApplyDone.value = false;
    isGeneralModuleSetupApplyDone.value = false;
  }

  void setSessionAccessCode(String code) {
    accessKey.value = code;
    sessionAccessCodeReady.value = true;
  }

  final ValueNotifier<int> bleManufacturerData = ValueNotifier<int>(0);

  final ValueNotifier<String> extZoneMode = ValueNotifier<String>(
    ExtOutDefaults.modeHex,
  );

  final ValueNotifier<int> isExtZoneEnabled = ValueNotifier<int>(
    ExtOutDefaults.enabledBle,
  );

  final ValueNotifier<int> extZoneHoldMode = ValueNotifier<int>(
    ExtOutDefaults.holdModeBle,
  );

  final ValueNotifier<int> isResetAllowed = ValueNotifier<int>(
    ExtOutDefaults.resetAllowedBle,
  );

  final ValueNotifier<int> extZoneActuatorType = ValueNotifier<int>(
    ExtOutDefaults.actuatorTypeBle,
  );

  final ValueNotifier<int> extZoneFunction = ValueNotifier<int>(
    ExtOutDefaults.functionBle,
  );

  final ValueNotifier<int> extZoneCountdownAuto = ValueNotifier<int>(
    ExtOutDefaults.countdownAutoBle,
  );

  final ValueNotifier<int> extZoneCountdownMan = ValueNotifier<int>(
    ExtOutDefaults.countdownManBle,
  );

  final ValueNotifier<int> extZoneReleaseTime = ValueNotifier<int>(
    ExtOutDefaults.releaseTimeBle,
  );

  final ValueNotifier<int> extZoneResetDelay = ValueNotifier<int>(
    ExtOutDefaults.resetDelayBle,
  );

  final ValueNotifier<int> extZoneAction = ValueNotifier<int>(
    ExtOutDefaults.actionBle,
  );

  final ValueNotifier<String> extZoneText = ValueNotifier<String>(
    "EXT-Out-Text------001",
  );

  final ValueNotifier<bool> isExtOutCommandFetchActive = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isExtOutCommandApplyActive = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isExtOutApplyButtonActive = ValueNotifier<bool>(
    true,
  );

  final ValueNotifier<bool> isExtOutApplyDone = ValueNotifier<bool>(false);

  final ValueNotifier<bool> isExtOutFetchDone = ValueNotifier<bool>(false);

  final ValueNotifier<bool> isInputSetupFetchCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<String> inputSetupText = ValueNotifier<String>(
    InputDefaults.inputText,
  );

  final ValueNotifier<int> inputSetupGroup = ValueNotifier<int>(
    InputDefaults.groupBle,
  );

  final ValueNotifier<int> inputSetupFunction = ValueNotifier<int>(
    InputDefaults.functionBle,
  );

  final ValueNotifier<bool> isInputSetupEnabled = ValueNotifier<bool>(
    InputDefaults.enabledBle,
  );

  final ValueNotifier<bool> isInputSetupTest = ValueNotifier<bool>(
    InputDefaults.testBle,
  );

  final ValueNotifier<bool> isInputSetupInverted = ValueNotifier<bool>(
    InputDefaults.invertedBle,
  );

  final ValueNotifier<bool> isInputSetupApplyActive = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isInputSetupApplyDone = ValueNotifier<bool>(false);

  final ValueNotifier<bool> isInputSetupFetchDone = ValueNotifier<bool>(false);

  final ValueNotifier<String> inputMode = ValueNotifier<String>("");

  final ValueNotifier<bool> isRelaySetupFetchCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isRelaySetupCommandApplyActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<String> relayOneSetupOutputText = ValueNotifier<String>(
    RelayDefaults.outputText,
  );

  final ValueNotifier<int> relayOneSetupGroup = ValueNotifier<int>(
    RelayDefaults.groupBle,
  );

  final ValueNotifier<int> relayOneSetupFunction = ValueNotifier<int>(
    RelayDefaults.functionBle,
  );

  final ValueNotifier<String> relayOneSetupDynamicText = ValueNotifier<String>(
    RelayDefaults.zoneNumberForRelay(0),
  );

  final ValueNotifier<bool> isRelayOneSetupEnabled = ValueNotifier<bool>(
    RelayDefaults.enabledBle,
  );

  final ValueNotifier<bool> isRelayOneSetupTest = ValueNotifier<bool>(
    RelayDefaults.testBle,
  );

  final ValueNotifier<String> relayTwoSetupOutputText = ValueNotifier<String>(
    RelayDefaults.outputText,
  );

  final ValueNotifier<int> relayTwoSetupGroup = ValueNotifier<int>(
    RelayDefaults.groupBle,
  );

  final ValueNotifier<int> relayTwoSetupFunction = ValueNotifier<int>(
    RelayDefaults.functionBle,
  );

  final ValueNotifier<String> relayTwoSetupDynamicText = ValueNotifier<String>(
    RelayDefaults.zoneNumberForRelay(1),
  );

  final ValueNotifier<bool> isRelayTwoSetupEnabled = ValueNotifier<bool>(
    RelayDefaults.enabledBle,
  );

  final ValueNotifier<bool> isRelayTwoSetupTest = ValueNotifier<bool>(
    RelayDefaults.testBle,
  );

  final ValueNotifier<String> relayThreeSetupOutputText = ValueNotifier<String>(
    RelayDefaults.outputText,
  );

  final ValueNotifier<int> relayThreeSetupGroup = ValueNotifier<int>(
    RelayDefaults.groupBle,
  );

  final ValueNotifier<int> relayThreeSetupFunction = ValueNotifier<int>(
    RelayDefaults.functionBle,
  );

  final ValueNotifier<String> relayThreeSetupDynamicText =
      ValueNotifier<String>(RelayDefaults.zoneNumberForRelay(2));

  final ValueNotifier<bool> isRelayThreeSetupEnabled = ValueNotifier<bool>(
    RelayDefaults.enabledBle,
  );

  final ValueNotifier<bool> isRelayThreeSetupTest = ValueNotifier<bool>(
    RelayDefaults.testBle,
  );

  final ValueNotifier<String> relayOneMode = ValueNotifier<String>("");

  final ValueNotifier<String> relayTwoMode = ValueNotifier<String>("");

  final ValueNotifier<String> relayThreeMode = ValueNotifier<String>("");

  final ValueNotifier<bool> isRelaySetupApplyDone = ValueNotifier<bool>(false);

  final ValueNotifier<bool> isRelaySetupFetchDone = ValueNotifier<bool>(false);

  final ValueNotifier<bool> isZoneSetupFetchCommandActive = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isZoneSetupCommandApplyActive = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isZoneSetupApplyDone = ValueNotifier<bool>(false);

  final ValueNotifier<bool> isZoneSetupFetchDone = ValueNotifier<bool>(false);

  final ValueNotifier<bool> isZoneOneSetupEnabled = ValueNotifier<bool>(
    ZoneDefaults.enabledBle,
  );

  final ValueNotifier<bool> isZoneOneSetupTest = ValueNotifier<bool>(
    ZoneDefaults.testBle,
  );

  final ValueNotifier<String> zoneOneSetupText = ValueNotifier<String>(
    ZoneDefaults.text,
  );

  final ValueNotifier<int> zoneOneSetupType = ValueNotifier<int>(
    ZoneDefaults.typeBle,
  );

  final ValueNotifier<int> zoneOneSetupDetectionMode = ValueNotifier<int>(
    ZoneDefaults.detectionModeBle,
  );

  final ValueNotifier<String> zoneOneSetupMode = ValueNotifier<String>("");

  final ValueNotifier<String> zoneOneSetupVerificationTime =
      ValueNotifier<String>(ZoneDefaults.verificationTime);

  final ValueNotifier<bool> isZoneTwoSetupEnabled = ValueNotifier<bool>(
    ZoneDefaults.enabledBle,
  );

  final ValueNotifier<bool> isZoneTwoSetupTest = ValueNotifier<bool>(
    ZoneDefaults.testBle,
  );

  final ValueNotifier<String> zoneTwoSetupText = ValueNotifier<String>(
    ZoneDefaults.text,
  );

  final ValueNotifier<int> zoneTwoSetupType = ValueNotifier<int>(
    ZoneDefaults.typeBle,
  );

  final ValueNotifier<int> zoneTwoSetupDetectionMode = ValueNotifier<int>(
    ZoneDefaults.detectionModeBle,
  );

  final ValueNotifier<String> zoneTwoSetupMode = ValueNotifier<String>("");

  final ValueNotifier<String> zoneTwoSetupVerificationTime =
      ValueNotifier<String>(ZoneDefaults.verificationTime);

  final ValueNotifier<bool> isZoneThreeSetupEnabled = ValueNotifier<bool>(
    ZoneDefaults.enabledBle,
  );

  final ValueNotifier<bool> isZoneThreeSetupTest = ValueNotifier<bool>(
    ZoneDefaults.testBle,
  );

  final ValueNotifier<String> zoneThreeSetupText = ValueNotifier<String>(
    ZoneDefaults.text,
  );

  final ValueNotifier<int> zoneThreeSetupType = ValueNotifier<int>(
    ZoneDefaults.typeBle,
  );

  final ValueNotifier<int> zoneThreeSetupDetectionMode = ValueNotifier<int>(
    ZoneDefaults.detectionModeBle,
  );

  final ValueNotifier<String> zoneThreeSetupMode = ValueNotifier<String>("");

  final ValueNotifier<String> zoneThreeSetupVerificationTime =
      ValueNotifier<String>(ZoneDefaults.verificationTime);

  final ValueNotifier<bool> isRadioSetupFetchCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isRadioSetupCommandApplyActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isRadioSetupApplyDone = ValueNotifier<bool>(false);

  final ValueNotifier<bool> isRadioSetupEnabled = ValueNotifier<bool>(false);
  final ValueNotifier<int> radioSetupModule = ValueNotifier<int>(0);
  final ValueNotifier<String> radioSetupName = ValueNotifier<String>("");
  final ValueNotifier<String> radioSetupNo = ValueNotifier<String>("");
  final ValueNotifier<bool> isRadioSetupAdvertised = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isRadioSetupConnected = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isRadioSetupServiced = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isRadioSetupProgrammed = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isRadioSetupBooted = ValueNotifier<bool>(false);

  final ValueNotifier<bool> isModuleSetupFetchCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<int> moduleNo = ValueNotifier<int>(0);
  final ValueNotifier<bool> moduleEnabled = ValueNotifier<bool>(false);
  final ValueNotifier<String> moduleProduct = ValueNotifier<String>("");
  final ValueNotifier<int> moduleId = ValueNotifier<int>(0);
  final ValueNotifier<int> moduleRevision = ValueNotifier<int>(0);
  final ValueNotifier<String> moduleHardware = ValueNotifier<String>("");
  final ValueNotifier<String> moduleFirmware = ValueNotifier<String>("");
  final ValueNotifier<String> moduleDate = ValueNotifier<String>("");
  final ValueNotifier<int> moduleProtocol = ValueNotifier<int>(0);

  final ValueNotifier<bool> isLBusSetupFetchCommandActive = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isLBusSetupApplyCommandActive = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isLBusSetupApplyDone = ValueNotifier<bool>(false);

  final ValueNotifier<List<LBusSetupData>> lBusSetupDataList =
      ValueNotifier<List<LBusSetupData>>(
        List.generate(LBusDefaults.busCount, (_) => const LBusSetupData()),
      );

  final ValueNotifier<List<int>> enabledLBusNumbers = ValueNotifier<List<int>>(
    [],
  );

  final ValueNotifier<bool> isLbusFetchHasErrors = ValueNotifier<bool>(false);

  final ValueNotifier<List<String>> lbusFetchErrors =
      ValueNotifier<List<String>>([]);

  final ValueNotifier<bool> isSounderSetupFetchCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isSounderSetupApplyCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isSounderSetupApplyDone = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isSounderSetupFetchDone = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isSystemConfigFetchCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isSystemConfigApplyCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isSystemConfigFetchDone = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isSystemConfigApplyDone = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<int> sounderOneRelayFunctionGroup = ValueNotifier<int>(
    SounderDefaults.groupGeneralBle,
  );
  final ValueNotifier<int> sounderOneRelayFunction = ValueNotifier<int>(
    SounderDefaults.functionFireSndBle,
  );
  final ValueNotifier<int> sounderOneFunctionNo = ValueNotifier<int>(0);
  final ValueNotifier<String> sounderOneOutputText = ValueNotifier<String>(
    SounderDefaults.outputText,
  );
  final ValueNotifier<bool> isSounderOneEnabled = ValueNotifier<bool>(
    SounderDefaults.enabledBle,
  );
  final ValueNotifier<bool> isSounderOneTest = ValueNotifier<bool>(
    SounderDefaults.testBle,
  );
  final ValueNotifier<bool> isSounderOneNormal = ValueNotifier<bool>(
    SounderDefaults.normalBle,
  );
  final ValueNotifier<String> sounderOneRelayOutputMode = ValueNotifier<String>(
    "",
  );

  final ValueNotifier<int> sounderTwoRelayFunctionGroup = ValueNotifier<int>(
    SounderDefaults.groupGeneralBle,
  );
  final ValueNotifier<int> sounderTwoRelayFunction = ValueNotifier<int>(
    SounderDefaults.functionFireSndBle,
  );
  final ValueNotifier<int> sounderTwoFunctionNo = ValueNotifier<int>(0);
  final ValueNotifier<String> sounderTwoOutputText = ValueNotifier<String>(
    SounderDefaults.outputText,
  );
  final ValueNotifier<bool> isSounderTwoEnabled = ValueNotifier<bool>(
    SounderDefaults.enabledBle,
  );
  final ValueNotifier<bool> isSounderTwoTest = ValueNotifier<bool>(
    SounderDefaults.testBle,
  );
  final ValueNotifier<bool> isSounderTwoNormal = ValueNotifier<bool>(
    SounderDefaults.normalBle,
  );
  final ValueNotifier<String> sounderTwoRelayOutputMode = ValueNotifier<String>(
    "",
  );

  final ValueNotifier<int> sounderThreeRelayFunctionGroup = ValueNotifier<int>(
    SounderDefaults.groupGeneralBle,
  );
  final ValueNotifier<int> sounderThreeRelayFunction = ValueNotifier<int>(
    SounderDefaults.functionFireSndBle,
  );
  final ValueNotifier<int> sounderThreeFunctionNo = ValueNotifier<int>(0);
  final ValueNotifier<String> sounderThreeOutputText = ValueNotifier<String>(
    SounderDefaults.outputText,
  );
  final ValueNotifier<bool> isSounderThreeEnabled = ValueNotifier<bool>(
    SounderDefaults.enabledBle,
  );
  final ValueNotifier<bool> isSounderThreeTest = ValueNotifier<bool>(
    SounderDefaults.testBle,
  );
  final ValueNotifier<bool> isSounderThreeNormal = ValueNotifier<bool>(
    SounderDefaults.normalBle,
  );
  final ValueNotifier<String> sounderThreeRelayOutputMode =
      ValueNotifier<String>("");

  final ValueNotifier<bool> isSounderGeneralEnabled = ValueNotifier<bool>(
    SounderDefaults.generalEnabledBle,
  );
  final ValueNotifier<String> sounderGeneralMode = ValueNotifier<String>("");
  final ValueNotifier<bool> isSounderGeneralTest = ValueNotifier<bool>(
    SounderDefaults.generalTestBle,
  );
  final ValueNotifier<int> sounderGeneralAction = ValueNotifier<int>(
    SounderDefaults.generalActionBle,
  );
  final ValueNotifier<bool> isSounderGeneralDelay = ValueNotifier<bool>(
    SounderDefaults.delayedBle,
  );
  final ValueNotifier<int> sounderGeneralDelay = ValueNotifier<int>(
    SounderDefaults.delayBle,
  );

  final ValueNotifier<bool> isZoneOneEnabled = ValueNotifier<bool>(
    SounderDefaults.enabledBle,
  );
  final ValueNotifier<bool> isZoneOneTest = ValueNotifier<bool>(
    SounderDefaults.testBle,
  );
  final ValueNotifier<int> zoneOneAction = ValueNotifier<int>(
    SounderDefaults.actionContinuousBle,
  );
  final ValueNotifier<String> sounderZoneOneMode = ValueNotifier<String>("");

  final ValueNotifier<bool> isZoneTwoEnabled = ValueNotifier<bool>(
    SounderDefaults.enabledBle,
  );
  final ValueNotifier<bool> isZoneTwoTest = ValueNotifier<bool>(
    SounderDefaults.testBle,
  );
  final ValueNotifier<int> zoneTwoAction = ValueNotifier<int>(
    SounderDefaults.actionContinuousBle,
  );
  final ValueNotifier<String> sounderZoneTwoMode = ValueNotifier<String>("");

  final ValueNotifier<bool> isZoneThreeEnabled = ValueNotifier<bool>(
    SounderDefaults.enabledBle,
  );
  final ValueNotifier<bool> isZoneThreeTest = ValueNotifier<bool>(
    SounderDefaults.testBle,
  );
  final ValueNotifier<int> zoneThreeAction = ValueNotifier<int>(
    SounderDefaults.actionContinuousBle,
  );
  final ValueNotifier<String> sounderZoneThreeMode = ValueNotifier<String>("");
  final ValueNotifier<bool> isExtOutOneEnabled = ValueNotifier<bool>(
    SounderDefaults.enabledBle,
  );
  final ValueNotifier<bool> isExtOutOneTest = ValueNotifier<bool>(
    SounderDefaults.testBle,
  );
  final ValueNotifier<int> extoutOneCountdownAction = ValueNotifier<int>(
    SounderDefaults.countdownActionBle,
  );
  final ValueNotifier<int> extoutOneHoldAction = ValueNotifier<int>(
    SounderDefaults.holdActionBle,
  );
  final ValueNotifier<int> extoutOneReleaseAction = ValueNotifier<int>(
    SounderDefaults.releaseActionBle,
  );
  final ValueNotifier<String> sounderExtOutOneMode = ValueNotifier<String>("");

  final ValueNotifier<bool> isExtOutTwoEnabled = ValueNotifier<bool>(
    SounderDefaults.enabledBle,
  );
  final ValueNotifier<bool> isExtOutTwoTest = ValueNotifier<bool>(
    SounderDefaults.testBle,
  );
  final ValueNotifier<int> extoutTwoCountdownAction = ValueNotifier<int>(
    SounderDefaults.countdownActionBle,
  );
  final ValueNotifier<int> extoutTwoHoldAction = ValueNotifier<int>(
    SounderDefaults.holdActionBle,
  );
  final ValueNotifier<int> extoutTwoReleaseAction = ValueNotifier<int>(
    SounderDefaults.releaseActionBle,
  );
  final ValueNotifier<String> sounderExtOutTwoMode = ValueNotifier<String>("");

  final ValueNotifier<bool> isExtOutThreeEnabled = ValueNotifier<bool>(
    SounderDefaults.enabledBle,
  );
  final ValueNotifier<bool> isExtOutThreeTest = ValueNotifier<bool>(
    SounderDefaults.testBle,
  );
  final ValueNotifier<int> extoutThreeCountdownAction = ValueNotifier<int>(
    SounderDefaults.countdownActionBle,
  );
  final ValueNotifier<int> extoutThreeHoldAction = ValueNotifier<int>(
    SounderDefaults.holdActionBle,
  );
  final ValueNotifier<int> extoutThreeReleaseAction = ValueNotifier<int>(
    SounderDefaults.releaseActionBle,
  );
  final ValueNotifier<String> sounderExtOutThreeMode = ValueNotifier<String>(
    "",
  );

  final ValueNotifier<bool> isServiceDueFetchCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isServiceDueApplyCommandActive =
      ValueNotifier<bool>(false);
  final ValueNotifier<bool> isServiceDueApplyDone = ValueNotifier<bool>(false);
  final ValueNotifier<int> serviceDueYear = ValueNotifier<int>(
    ServiceDueDefaults.year,
  );
  final ValueNotifier<int> serviceDueMonth = ValueNotifier<int>(
    ServiceDueDefaults.month,
  );
  final ValueNotifier<int> serviceDueDay = ValueNotifier<int>(
    ServiceDueDefaults.day,
  );
  final ValueNotifier<int> serviceDueHour = ValueNotifier<int>(
    ServiceDueDefaults.hour,
  );
  final ValueNotifier<int> serviceDueMinute = ValueNotifier<int>(
    ServiceDueDefaults.minute,
  );
  final ValueNotifier<String> serviceDueCompany = ValueNotifier<String>(
    ServiceDueDefaults.company,
  );
  final ValueNotifier<String> serviceDueContact = ValueNotifier<String>(
    ServiceDueDefaults.contact,
  );
  final ValueNotifier<int> serviceDueReminder = ValueNotifier<int>(
    ServiceDueDefaults.reminderBle,
  );

  final ValueNotifier<bool> isAccessCodeSetupFetchCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isAccessCodeSetupApplyCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isAccessCodeSetupApplyDone = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isAccessCodeSetupFetchDone = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<List<AccessCodeSetupData>> accessCodeSetupDataList =
      ValueNotifier<List<AccessCodeSetupData>>(AccessCodeDefaults.all());

  final ValueNotifier<bool> isPanelInfoSetupFetchCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isPanelInfoSetupApplyCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isPanelInfoSetupApplyDone = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isPanelPropertiesFetchDone = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<bool> isPanelPropertiesApplyDone = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<int> panelInfoPanelNo = ValueNotifier<int>(
    PanelInfoDefaults.panelNoBle,
  );
  final ValueNotifier<String> panelInfoPanelName = ValueNotifier<String>(
    PanelInfoDefaults.panelNameBle,
  );
  final ValueNotifier<int> panelInfoYear = ValueNotifier<int>(0);
  final ValueNotifier<int> panelInfoMonth = ValueNotifier<int>(0);
  final ValueNotifier<int> panelInfoDay = ValueNotifier<int>(0);
  final ValueNotifier<int> panelInfoHour = ValueNotifier<int>(0);
  final ValueNotifier<int> panelInfoMinute = ValueNotifier<int>(0);
  final ValueNotifier<int> panelInfoSecond = ValueNotifier<int>(0);

  final ValueNotifier<bool> isPanelDateTimeApplyCommandActive =
      ValueNotifier<bool>(false);
  final ValueNotifier<bool> isPanelDateTimeApplyDone = ValueNotifier<bool>(
    false,
  );
  final ValueNotifier<int> panelDateTimeHour = ValueNotifier<int>(0);
  final ValueNotifier<int> panelDateTimeMinute = ValueNotifier<int>(0);
  final ValueNotifier<int> panelDateTimeSecond = ValueNotifier<int>(0);
  final ValueNotifier<int> panelDateTimeDay = ValueNotifier<int>(1);
  final ValueNotifier<int> panelDateTimeMonth = ValueNotifier<int>(1);
  final ValueNotifier<int> panelDateTimeYear = ValueNotifier<int>(2010);
  final ValueNotifier<int> panelInfoEventReminderDelay = ValueNotifier<int>(
    PanelInfoDefaults.delayBle,
  );

  final ValueNotifier<bool> isGeneralModuleSetupFetchCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isGeneralModuleSetupApplyCommandActive =
      ValueNotifier<bool>(false);

  final ValueNotifier<bool> isGeneralModuleSetupApplyDone = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<int> generalModuleLvlTimeOut = ValueNotifier<int>(
    GeneralModuleDefaults.lvlTimeoutBle,
  );
  final ValueNotifier<int> generalModuleSilenceBuzzerLvl = ValueNotifier<int>(
    GeneralModuleDefaults.silenceBuzzerLevelIndex,
  );
  final ValueNotifier<int> generalModuleSilenceSounderLvl = ValueNotifier<int>(
    GeneralModuleDefaults.silenceSoundersLevelIndex,
  );
  final ValueNotifier<int> generalModuleResetLvl = ValueNotifier<int>(
    GeneralModuleDefaults.resetLevelIndex,
  );
  final ValueNotifier<int> generalModuleFaultLatching = ValueNotifier<int>(
    GeneralModuleDefaults.faultLatchingIndex,
  );

  final ValueNotifier<bool> isAdcSetupFetchCommandActive = ValueNotifier<bool>(
    false,
  );

  /// Live diagnostic readings in [AdcValues.labels] order.
  final List<ValueNotifier<double>> adcSenseValues = List.generate(
    AdcValues.labels.length,
    (_) => ValueNotifier<double>(0),
  );

  final ValueNotifier<bool> isNetworkPacketProcess = ValueNotifier<bool>(true);
  final ValueNotifier<String> receivedPanelName = ValueNotifier<String>("");

  /// Firmware panel ID from the module-ID reply, shared by USB and BLE caches.
  final ValueNotifier<String> receivedPanelId = ValueNotifier<String>("");
  final ValueNotifier<int?> receivedSystemConfigCrc = ValueNotifier<int?>(null);
  final ValueNotifier<String> receivedHardwareVersion = ValueNotifier<String>(
    "",
  );
  final ValueNotifier<String> receivedFirmwareVersion = ValueNotifier<String>(
    "",
  );
  final ValueNotifier<String> receivedFirmwareDate = ValueNotifier<String>("");
  final ValueNotifier<String> receivedProtocolVersion = ValueNotifier<String>(
    "",
  );

  final ValueNotifier<bool> isEventLogRetrievalFetchCommandActive =
      ValueNotifier<bool>(false);

  BleStates bleCurrentState = BleStates.IDLE;
  DeviceConnectState deviceConnectState = DeviceConnectState.notConnected;

  bool processNextOtaFrame = true;
  int txData = 1;

  int pollWaitRspTimeoutCnt = 0;

  int receivedPollCount = 0;

  BleProcess(this.bleManager) {
    final now = DateTime.now();
    panelInfoYear.value = now.year;
    panelInfoMonth.value = now.month;
    panelInfoDay.value = now.day;
    panelInfoHour.value = now.hour;
    panelInfoMinute.value = now.minute;
    panelInfoSecond.value = now.second;
    panelDateTimeHour.value = now.hour;
    panelDateTimeMinute.value = now.minute;
    panelDateTimeSecond.value = now.second;
    panelDateTimeDay.value = now.day;
    panelDateTimeMonth.value = now.month;
    panelDateTimeYear.value = now.year;
  }

  Future<void> bleRxFrameProcess(BleRxFrame rx) async {
    if (_takeFirmwareCompleteResponse(rx)) return;
    if (_takeLedTestResponse(rx)) return;
    if (_takeEngineeringMajorResponse(rx)) return;

    if (liveEventPhase != LiveEventPhase.idle) {
      await _handleLiveEventFrame(rx);
      return;
    }

    if (!_isBulkTransferCommand(rx.payload) || _isInstructionCtrlStartReply()) {
      final String? ctrlMessage = _ctrlStatusError(rx.payload);
      if (ctrlMessage != null) {
        InputSetupPayloadDebug.logBleFrame(
          'RECEIVE',
          'ctrl-status $ctrlMessage',
          rx.payload,
        );
        _rejectCtrlMessage(
          ctrlMessage,
          invalidKey: ctrlMessage == StringConstants.ctrlInvalidKey,
        );
        return;
      }
    }

    if (newEventLogPhase != NewEventLogPhase.idle) {
      await _handleNewEventLogFrame(rx);
      return;
    }

    rxTimeoutRetryCount = 0;
    pollWaitRspTimeoutCnt = 0;
    nackRetryCount = 0;
    resetNetworkFlowRestartCount();

    bleManager.u8RxPktCnt = rx.payload[4];

    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      'the notify otaProcessState: ${bleManager.otaProcessState}',
      rx.payload,
    );

    if (rx.payload[3] == 0x03) {
      isOtaCompleted = true;
      processNextOtaFrame = false;
      bleManager.otaProcessState = OtaProcessState.notInUse;
      cancelOperationDeadline();
      cancelRxTimeout();
      return;
    }

    switch (bleManager.otaProcessState) {
      case OtaProcessState.sendNetworkPacket:
        checkForNetworkPacketRsp = 1;
        break;

      case OtaProcessState.sendPollPacket:
        bleManager.otaProcessState = OtaProcessState.sendAccessKeyPacket;
        startRxTimeout();
        await bleManager.sendAccessKeyPkt();
        break;

      case OtaProcessState.sendAccessKeyPacket:
        bleManager.otaProcessState = OtaProcessState.sendContinuousPollPacket;
        checkForAccessKeyCmdRsp = 1;
        startAccessKeyPollDeadline();
        break;

      case OtaProcessState.sendContinuousPollPacket:
        bleManager.otaProcessState = OtaProcessState.sendContinuousPollPacket;
        break;

      case OtaProcessState.sendControlCmdPacket:
        if (logRetreivalEnded) {
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
        } else {
          bleManager.otaProcessState = OtaProcessState.sendContinuousPollPacket;
        }
        checkForCtrlCmdRsp = 1;
        break;

      case OtaProcessState.sendStopCntrlCmdPkt:
        if (checkForCtrlCmdRsp == 1) {
          logRetreivalEnded = true;
          isEventLogRetrievalFetchCommandActive.value = false;
          bleManager.otaProcessState = OtaProcessState.sendStopCntrlCmdPkt;
          break;
        } else {
          bleManager.otaProcessState = OtaProcessState.sendControlCmdPacket;
          checkForAccessKeyCmdRsp = 0;
          startRxTimeout();
          await bleManager.sendStartCntrlCmdPkt();
          break;
        }

      case OtaProcessState.notInUse:
        break;

      case OtaProcessState.sendExtOutSetupFetchCmdPkt:
        checkForExtCmdFetchRes = 1;
        break;

      case OtaProcessState.sendExtOutSetupApplyCmdPkt:
        checkForExtCmdApplyRes = 1;
        break;

      case OtaProcessState.sendDipSettingFetchCmd:
        checkDipSetCmdRsp = 1;
        break;

      case OtaProcessState.sendInputSetupFetchCmdPkt:
        checkForInputSetupFetchRes = 1;
        break;

      case OtaProcessState.sendInputSetupApplyCmdPkt:
        checkForInputSetupApplyRes = 1;
        break;

      case OtaProcessState.sendRelaySetupFetchCmdPkt:
        checkForRelaySetupFetchRes = 1;
        break;

      case OtaProcessState.sendRelaySetupApplyCmdPkt:
        checkForRelaySetupApplyRes = 1;
        break;

      case OtaProcessState.sendZoneSetupFetchCmdPkt:
        checkForZoneSetupFetchRes = 1;
        break;

      case OtaProcessState.sendZoneSetupApplyCmdPkt:
        checkForZoneSetupApplyRes = 1;
        break;

      case OtaProcessState.sendRadioSetupFetchCmdPkt:
        checkForRadioSetupFetchRes = 1;
        break;

      case OtaProcessState.sendRadioSetupApplyCmdPkt:
        checkForRadioSetupApplyRes = 1;
        break;

      case OtaProcessState.sendModuleSetupFetchCmdPkt:
        checkForModuleSetupFetchRes = 1;
        break;

      case OtaProcessState.sendLBusSetupFetchCmdPkt:
        checkForLBusSetupFetchRes = 1;
        break;

      case OtaProcessState.sendLBusSetupApplyCmdPkt:
        checkForLBusSetupApplyRes = 1;
        break;

      case OtaProcessState.sendSounderSetupFetchCmdPkt:
        checkForSounderSetupFetchRes = 1;
        break;

      case OtaProcessState.sendSounderSetupApplyCmdPkt:
        checkForSounderSetupApplyRes = 1;
        break;

      case OtaProcessState.sendPanelDateTimeApplyCmdPkt:
        checkForPanelDateTimeApplyRes = 1;
        break;

      case OtaProcessState.sendSystemConfigFetchCmdPkt:
        checkForSystemConfigFetchRes = 1;
        break;

      case OtaProcessState.sendSystemConfigApplyCmdPkt:
        checkForSystemConfigApplyRes = 1;
        break;

      case OtaProcessState.sendServiceDueFetchCmdPkt:
        checkForServiceDueFetchRes = 1;
        break;

      case OtaProcessState.sendServiceDueApplyCmdPkt:
        checkForServiceDueApplyRes = 1;
        break;

      case OtaProcessState.sendAccessCodeSetupFetchCmdPkt:
        checkForAccessCodeSetupFetchRes = 1;
        break;

      case OtaProcessState.sendAccessCodeSetupApplyCmdPkt:
        checkForAccessCodeSetupApplyRes = 1;
        break;

      case OtaProcessState.sendPanelInfoSetupFetchCmdPkt:
        checkForPanelInfoSetupFetchRes = 1;
        break;

      case OtaProcessState.sendPanelInfoSetupApplyCmdPkt:
        checkForPanelInfoSetupApplyRes = 1;
        break;

      case OtaProcessState.sendGeneralModuleSetupFetchCmdPkt:
        checkForGeneralModuleSetupFetchRes = 1;
        break;

      case OtaProcessState.sendGeneralModuleSetupApplyCmdPkt:
        checkForGeneralModuleSetupApplyRes = 1;
        break;

      case OtaProcessState.sendPanelPropertiesSetupFetchCmdPkt:
        checkForPanelPropertiesFetchRes = 1;
        break;

      case OtaProcessState.sendPanelPropertiesSetupApplyCmdPkt:
        checkForPanelPropertiesApplyRes = 1;
        break;

      case OtaProcessState.sendLiveEventsRetrievalFetchCmdPkt:
        checkForLiveEventsRetrievalRes = 1;
        bleManager.otaProcessState = OtaProcessState.sendContinuousPollPacket;
        break;

      case OtaProcessState.sendAdcSetupFetchCmdPkt:
        checkForAdcSetupFetchRes = 1;
        break;

      case OtaProcessState.otaWaitRsp:
        break;
    }

    if (checkForNetworkPacketRsp == 1) {
      final List<int> networkPayload;
      if (isSessionAccessCodeValidationOnly) {
        InputSetupPayloadDebug.logBleFrame(
          'RECEIVE',
          'module-id-response',
          rx.payload,
        );
        final parsed = TsFrame.parse(rx.payload);
        if (!parsed.isValid) {
          print(
            'TX/RX: RECEIVE: module-id-response rejected '
            'packet (${rx.payload.length} bytes) '
            'dataLength=${parsed.dataLength} '
            'lengthOk=${parsed.lengthMatches} '
            'checksumOk=${parsed.checksumMatches} '
            'eotOk=${parsed.eotMatches}',
          );
          return;
        }
        networkPayload = _legacyCommandDataPayload(rx.payload, parsed);
      } else {
        networkPayload = rx.payload;
      }
      ModuleIdDataDef? moduleIdData;
      if (isSessionAccessCodeValidationOnly) {
        try {
          moduleIdData = ModuleIdPayload.readFromPacket(networkPayload);
          final panelId = moduleIdData.panelId.trim();
          if (panelId.isNotEmpty) {
            receivedPanelId.value = panelId;
          }
          receivedSystemConfigCrc.value = moduleIdData.systemConfigCrc;
        } catch (error) {
          debugPrint('MODULE_ID response could not be parsed: $error');
        }
      }
      if (bleManager.isUsbLink && isSessionAccessCodeValidationOnly) {
        if (moduleIdData != null) {
          _applyUsbModuleIdentity(moduleIdData);
        }
      } else if (receivedPanelName.value.isEmpty) {
        receivedPanelName.value = extractStringFromPayload(
          networkPayload,
          startIndex: 16,
        );
        _applyNetworkPacketVersionFields(networkPayload);
        _persistPanelNetworkSnapshotIfConnected();
      }

      isNetworkPacketProcess.value = false;
      checkForNetworkPacketRsp = 0;
      _otherPacketsRxTimeoutTimer?.cancel();
      _otherPacketsRxTimeoutTimer = null;
      if (isInputSetupFetchCommandActive.value ||
          isInputSetupApplyActive.value) {
        InputSetupPayloadDebug.logBleFrame(
          'RECEIVE',
          'network-response',
          rx.payload,
        );
      }

      if (isSessionAccessCodeValidationOnly) {
        ModuleIdPayload.logResponse(networkPayload);
        isSessionAccessCodeValidationOnly = false;
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        cancelRxTimeout();
        isAccessKeyValid.value = true;
        processDesc.value = '';
        return;
      }

      await _continueAfterNetworkPacket();
    }

    if (checkForLiveEventsRetrievalRes == 1) {
      if (rx.payload[10] == 0x02 && rx.payload[12] == 0x02) {
        int rxLastEvtLogNum =
            rx.payload[19] |
            (rx.payload[18] << 8) |
            (rx.payload[17] << 16) |
            (rx.payload[16] << 24);
        try {
          LogModel? parsedLog = _parseEventLogFromPayload(
            rx.payload,
            rxLastEvtLogNum,
          );
          if (parsedLog != null && parsedLog.eventId != "0") {
            isValidLogRecieved.value = true;
            final currentLogs = List<LogModel>.from(validEventLogs.value);
            currentLogs.add(parsedLog);
            validEventLogs.value = currentLogs;
          }
        } catch (_) {}
      }

      await Future.delayed(Duration(milliseconds: 300));

      startRxTimeout();
      await bleManager.sendPollPacket();
    }

    if (checkForAccessKeyCmdRsp == 1) {
      final int accessResult;
      final int accessLevel;
      if (isSessionAccessCodeValidationOnly) {
        final parsed = TsFrame.parse(rx.payload);
        InputSetupPayloadDebug.logBleFrame(
          'RECEIVE',
          'access-key-response',
          rx.payload,
        );
        if (!parsed.isValid || parsed.data.isEmpty) {
          print(
            'TX/RX: RECEIVE: access-key-response rejected '
            'packet (${rx.payload.length} bytes) '
            'dataLength=${parsed.dataLength} '
            'lengthOk=${parsed.lengthMatches} '
            'checksumOk=${parsed.checksumMatches} '
            'eotOk=${parsed.eotMatches}',
          );
          accessResult = -1;
          accessLevel = -1;
        } else {
          accessResult = parsed.data[0];
          accessLevel = parsed.data.length > 1 ? parsed.data[1] : -1;
        }
        print("acces code validation : $accessResult level : $accessLevel");
      } else {
        print(
          "TX/RX: Access code response sdcsc packet: ${rx.payload.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ')}",
        );
        accessResult = rx.payload.length > 13 ? rx.payload[13] : -1;
        accessLevel = rx.payload.length > 14 ? rx.payload[14] : -1;
        print("acces code validation : $accessResult level : $accessLevel");
      }
      if (_accessKeyGranted(accessResult, accessLevel)) {
        sessionAccessLevel.value = accessLevel;
        cancelAccessKeyPollDeadline();
        if (!isSessionAccessCodeValidationOnly &&
            (isInputSetupFetchCommandActive.value ||
                isInputSetupApplyActive.value)) {
          InputSetupPayloadDebug.logBleFrame(
            'RECEIVE',
            'access-key-response',
            rx.payload,
          );
        }
        if (isSessionAccessCodeValidationOnly) {
          checkForAccessKeyCmdRsp = 0;
          cancelAccessKeyPollDeadline();
          bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
          processDesc.value = StringConstants.sendingNetworkPacket;
          startRxTimeout();
          await bleManager.sendModuleIdPacket();
          return;
        } else if (isExtOutCommandFetchActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendExtOutSetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          processDesc.value = StringConstants.downloadExtOutSetup;
          startRxTimeout();
          await bleManager.sendExtOutSetupFetchCmdPkt();
        } else if (isExtOutCommandApplyActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendExtOutSetupApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          processDesc.value = StringConstants.applyingExtOutSetup;
          startRxTimeout();
          await bleManager.sendExtOutSetupApplyCmdPkt();
        } else if (isRelaySetupFetchCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendRelaySetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          relaySetupFetchCommandStep = 1;
          processDesc.value = "${StringConstants.downloadingRelay} 1/3";
          startRxTimeout();
          await bleManager.sendRelaySetupFetchFirstCmdPkt();
        } else if (isRelaySetupCommandApplyActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendRelaySetupApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          relaySetupApplyCommandStep = 1;
          processDesc.value = "${StringConstants.applyingRelay} 1/3";
          startRxTimeout();
          await bleManager.sendRelaySetupApplyFirstCmdPkt();
        } else if (isZoneSetupFetchCommandActive.value) {
          bleManager.otaProcessState = OtaProcessState.sendZoneSetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          zoneSetupFetchCommandStep = 1;
          processDesc.value = "${StringConstants.downloadingZone} 1/3";
          startRxTimeout();
          await bleManager.sendZoneSetupFetchFirstCmdPkt();
        } else if (isZoneSetupCommandApplyActive.value) {
          bleManager.otaProcessState = OtaProcessState.sendZoneSetupApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          zoneSetupApplyCommandStep = 1;
          processDesc.value = "${StringConstants.applyingZone} 1/3";
          startRxTimeout();
          await bleManager.sendZoneSetupApplyFirstCmdPkt();
        } else if (isRadioSetupFetchCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendRadioSetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          processDesc.value = StringConstants.downloadingRadio;
          startRxTimeout();
          await bleManager.sendRadioSetupFetchCmdPkt();
        } else if (isRadioSetupCommandApplyActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendRadioSetupApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          processDesc.value = StringConstants.applyingRadio;
          startRxTimeout();
          await bleManager.sendRadioSetupApplyCmdPkt();
        } else if (isModuleSetupFetchCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendModuleSetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          processDesc.value = StringConstants.downloadingModule;
          startRxTimeout();
          await bleManager.sendModuleSetupFetchCmdPkt();
        } else if (isLBusSetupFetchCommandActive.value) {
          bleManager.otaProcessState = OtaProcessState.sendLBusSetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          lBusSetupFetchCommandStep = 1;
          lBusSetupDataFetchCommandStep = 1;
          processDesc.value = "${StringConstants.downloadingLBus} 1/31";
          startRxTimeout();
          await bleManager.sendLBusSetupFetchCmdPkt(lBusNo: 1);
        } else if (isLBusSetupApplyCommandActive.value) {
          bleManager.otaProcessState = OtaProcessState.sendLBusSetupApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          lBusSetupApplyCommandStep = 1;
          processDesc.value = "${StringConstants.applyingLBus} 1/31";
          startRxTimeout();
          await bleManager.sendLBusSetupApplyCmdPkt(lBusNo: 1);
        } else if (isSounderSetupFetchCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendSounderSetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          checkForSounderSetupFetchRes = 1;
          sounderSetupFetchRelayCommandStep = 1;
          processDesc.value = StringConstants.downloadingSounder;
          startRxTimeout();
          await bleManager.sendSounderSetupFetchCmdPkt();
        } else if (isSounderSetupApplyCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendSounderSetupApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          checkForSounderSetupApplyRes = 1;
          sounderSetupApplyRelayCommandStep = 1;
          processDesc.value = StringConstants.applyingSounder;
          startRxTimeout();
          await bleManager.sendSounderSetupApplyCmdPkt();
        } else if (isPanelDateTimeApplyCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendPanelDateTimeApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          checkForPanelDateTimeApplyRes = 1;
          processDesc.value = StringConstants.applyingDateTime;
          startRxTimeout();
          await bleManager.sendPanelDateTimeApplyCmdPkt();
        } else if (isServiceDueFetchCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendPanelPropertiesSetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          checkForPanelPropertiesFetchRes = 1;
          processDesc.value = StringConstants.downloadingServiceDue;
          startRxTimeout();
          await bleManager.sendPanelPropertiesSetupFetchCmdPkt();
        } else if (isServiceDueApplyCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendPanelPropertiesSetupApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          checkForPanelPropertiesApplyRes = 1;
          processDesc.value = StringConstants.applyingServiceDue;
          startRxTimeout();
          await bleManager.sendPanelPropertiesSetupApplyCmdPkt();
        } else if (isAccessCodeSetupFetchCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendAccessCodeSetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          accessCodeSetupFetchCommandStep = 1;
          processDesc.value = "${StringConstants.downloadingAccessCodeOne} 1/8";
          startRxTimeout();
          await bleManager.sendAccessCodeSetupFetchCmdPkt(accessCodeNo: 1);
        } else if (isAccessCodeSetupApplyCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendAccessCodeSetupApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          accessCodeSetupApplyCommandStep = 1;
          processDesc.value = "${StringConstants.applyingAccessCodeOne} 1/8";
          startRxTimeout();
          await bleManager.sendAccessCodeSetupApplyCmdPkt(accessCodeNo: 1);
        } else if (isPanelInfoSetupFetchCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendPanelPropertiesSetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          checkForPanelPropertiesFetchRes = 1;
          processDesc.value = StringConstants.downloadingPanelInfo;
          startRxTimeout();
          await bleManager.sendPanelPropertiesSetupFetchCmdPkt();
        } else if (isPanelInfoSetupApplyCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendPanelPropertiesSetupApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          checkForPanelPropertiesApplyRes = 1;
          processDesc.value = StringConstants.applyingPanelInfo;
          startRxTimeout();
          await bleManager.sendPanelPropertiesSetupApplyCmdPkt();
        } else if (isGeneralModuleSetupFetchCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendPanelPropertiesSetupFetchCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          checkForPanelPropertiesFetchRes = 1;
          processDesc.value = StringConstants.downloadingGeneralModule;
          startRxTimeout();
          await bleManager.sendPanelPropertiesSetupFetchCmdPkt();
        } else if (isGeneralModuleSetupApplyCommandActive.value) {
          bleManager.otaProcessState =
              OtaProcessState.sendPanelPropertiesSetupApplyCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          checkForPanelPropertiesApplyRes = 1;
          processDesc.value = StringConstants.applyingGeneralModuleTimeOut;
          startRxTimeout();
          await bleManager.sendPanelPropertiesSetupApplyCmdPkt();
        } else if (isEventLogRetrievalFetchCommandActive.value) {
          bleManager.otaProcessState = OtaProcessState.sendStopCntrlCmdPkt;
          checkForAccessKeyCmdRsp = 0;
          startRxTimeout();
          await bleManager.sendStopCntrlCmdPkt();
        } else {
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForAccessKeyCmdRsp = 0;
          isAccessKeyValid.value = true;
        }
      } else {
        final String? failure = _accessKeyFailureMessage(
          accessResult,
          accessLevel,
        );
        if (failure != null) {
          _failAccessKey(failure);
          return;
        }
        if (_accessKeyPollStartedAt != null &&
            DateTime.now().difference(_accessKeyPollStartedAt!) >=
                accessKeyPollTimeoutDuration) {
          _onAccessKeyPollTimeout();
          return;
        }
        startRxTimeout(bumpOperationDeadline: false);
        if (!isSessionAccessCodeValidationOnly &&
            !isInputSetupFetchCommandActive.value &&
            !isInputSetupApplyActive.value) {
          await bleManager.sendPollPacket();
        }
      }
      if (isSessionAccessCodeValidationOnly) return;
    }

    if (isSessionAccessCodeValidationOnly) return;

    if (checkDipSetCmdRsp == 1) {
      if (rx.payload[12] == 0x1C) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkDipSetCmdRsp = 0;
        if (rx.payload[14] == 0x00) {
          isExtOutApplyButtonActive.value = true;
        } else {
          isExtOutApplyButtonActive.value = false;
        }
        isExtOutCommandFetchActive.value = false;
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForAdcSetupFetchRes == 1) {
      InputSetupPayloadDebug.logBleFrame(
        'RECEIVE',
        'diagnostics-fetch-response',
        rx.payload,
      );
      final parsed = TsFrame.parse(rx.payload);
      final bool isDiagnostics =
          rx.payload.length > TsFrame.commandOffset &&
          rx.payload[TsFrame.commandOffset] ==
              BleConstants.command.diagnosticsSetupFetch;
      if (isDiagnostics && parsed.isValid) {
        isAccessKeyValid.value = true;
        try {
          final readings = AdcParser.parseCommandData(parsed.data);
          final adc = AdcValues.fromList(readings);
          updateNotifiers(adc);
        } catch (error) {
          print(
            'TX/RX: RECEIVE: diagnostics-fetch-response rejected '
            'packet (${rx.payload.length} bytes) '
            'dataLength=${parsed.dataLength} error=$error',
          );
        }

        if (isAdcSetupFetchCommandActive.value) {
          await Future.delayed(const Duration(seconds: 2));
        }
        if (!isAdcSetupFetchCommandActive.value) {
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForAdcSetupFetchRes = 0;
          processDesc.value = StringConstants.adcSetupFetchCompleted;
        } else {
          startRxTimeout();
          await bleManager.sendDiagnosticsSetupFetchCmdPkt();
        }
      } else {
        print(
          'TX/RX: RECEIVE: diagnostics-fetch-response rejected '
          'packet (${rx.payload.length} bytes) '
          'commandOk=$isDiagnostics '
          'dataLength=${parsed.dataLength} '
          'lengthOk=${parsed.lengthMatches} '
          'checksumOk=${parsed.checksumMatches} '
          'eotOk=${parsed.eotMatches}',
        );
        startRxTimeout();
      }
    }

    if (checkForGeneralModuleSetupFetchRes == 1) {
      if (rx.payload[12] == 0x09) {
        processDesc.value =
            StringConstants.downloadingGeneralModuleSilenceBuzzerLvl;
        generalModuleLvlTimeOut.value = rx.payload[15] << 8 | rx.payload[16];
        startRxTimeout();
        await bleManager.sendGeneralModuleSilenceBuzzerLvlFetchCmdPkt();
      } else if (rx.payload[12] == 0x15 && rx.payload[13] == 0x09) {
        processDesc.value =
            StringConstants.downloadingGeneralModuleSilenceSounderLvl;
        generalModuleSilenceBuzzerLvl.value = rx.payload[14] - 1;
        startRxTimeout();
        await bleManager.sendGeneralModuleSilenceSounderLvlFetchCmdPkt();
      } else if (rx.payload[12] == 0x15 && rx.payload[13] == 0x0A) {
        processDesc.value = StringConstants.downloadingGeneralModuleResetLvl;
        generalModuleSilenceSounderLvl.value = rx.payload[14] - 2;
        startRxTimeout();
        await bleManager.sendGeneralModuleResetLvlFetchCmdPkt();
      } else if (rx.payload[12] == 0x15 && rx.payload[13] == 0x0C) {
        processDesc.value =
            StringConstants.downloadingGeneralModuleFaultLatching;
        generalModuleResetLvl.value = rx.payload[14] - 2;
        startRxTimeout();
        await bleManager.sendGeneralModuleFaultLatchingFetchCmdPkt();
      } else if (rx.payload[12] == 0x15 && rx.payload[13] == 0x12) {
        generalModuleFaultLatching.value = rx.payload[14];
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForGeneralModuleSetupFetchRes = 0;
        isGeneralModuleSetupFetchCommandActive.value = false;
        isAccessKeyValid.value = true;
        processDesc.value = StringConstants.generalModuleSetupFetchCompleted;
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.panel);
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForGeneralModuleSetupApplyRes == 1) {
      if (rx.payload[10] == 0x83 &&
          rx.payload[12] == 0x02 &&
          generalModuleSetupApplyCommandStep == 1) {
        generalModuleSetupApplyCommandStep = 2;
        processDesc.value =
            StringConstants.applyingGeneralModuleSilenceBuzzerLvl;
        startRxTimeout();
        await bleManager.sendGeneralModuleSilenceBuzzerLvlApplyCmdPkt();
      } else if (rx.payload[10] == 0x83 &&
          rx.payload[12] == 0x02 &&
          generalModuleSetupApplyCommandStep == 2) {
        generalModuleSetupApplyCommandStep = 3;
        processDesc.value =
            StringConstants.applyingGeneralModuleSilenceSounderLvl;
        startRxTimeout();
        await bleManager.sendGeneralModuleSilenceSounderLvlApplyCmdPkt();
      } else if (rx.payload[10] == 0x83 &&
          rx.payload[12] == 0x02 &&
          generalModuleSetupApplyCommandStep == 3) {
        generalModuleSetupApplyCommandStep = 4;
        processDesc.value = StringConstants.applyingGeneralModuleResetLvl;
        startRxTimeout();
        await bleManager.sendGeneralModuleResetLvlApplyCmdPkt();
      } else if (rx.payload[10] == 0x83 &&
          rx.payload[12] == 0x02 &&
          generalModuleSetupApplyCommandStep == 4) {
        generalModuleSetupApplyCommandStep = 5;
        processDesc.value = StringConstants.applyingGeneralModuleFaultLatching;
        startRxTimeout();
        await bleManager.sendGeneralModuleFaultLatchingApplyCmdPkt();
      } else if (rx.payload[10] == 0x83 &&
          rx.payload[12] == 0x02 &&
          generalModuleSetupApplyCommandStep == 5) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForGeneralModuleSetupApplyRes = 0;
        isGeneralModuleSetupApplyCommandActive.value = false;
        isGeneralModuleSetupApplyDone.value = true;
        isAccessKeyValid.value = true;
        processDesc.value = StringConstants.generalModuleSetupApplyCompleted;
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.panel);
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForPanelPropertiesFetchRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'panel-properties-fetch-response',
      );
      if (view != null &&
          view[12] == BleConstants.command.panelPropertiesSetup) {
        PanelPropertiesSetupPayloadDebug.logStruct('fetch-rx', view);
        final config = PanelPropertiesSetupPayload.readFromPacket(view);
        PanelPropertiesSetupPayload.applyToBleProcess(config, this);
        _finishPanelPropertiesFetch();
      }
    }

    if (checkForPanelPropertiesApplyRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'panel-properties-apply-response',
      );
      if (view != null && view[10] == 0x83) {
        _finishPanelPropertiesApply();
      }
    }

    if (checkForPanelInfoSetupFetchRes == 1) {
      if (rx.payload[12] == 0x08) {
        panelInfoPanelNo.value = rx.payload[16];
        panelInfoPanelName.value = extractStringFromPayload(
          rx.payload,
          startIndex: 18,
        );
        startRxTimeout();
        await bleManager.sendPanelInfoDateTimeFetchCmdPkt();
      } else if (rx.payload[12] == 0x01) {
        panelInfoYear.value = (rx.payload[13] << 8) | rx.payload[14];
        panelInfoMonth.value = rx.payload[15];
        panelInfoDay.value = rx.payload[16];
        panelInfoHour.value = rx.payload[17];
        panelInfoMinute.value = rx.payload[18];
        panelInfoSecond.value = rx.payload[19];
        startRxTimeout();
        await bleManager.sendPanelInfoEventReminderDelayFetchCmdPkt();
      } else if (rx.payload[12] == 0x09) {
        panelInfoEventReminderDelay.value =
            (rx.payload[15] << 8) | rx.payload[16];
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForPanelInfoSetupFetchRes = 0;
        isPanelInfoSetupFetchCommandActive.value = false;
        isAccessKeyValid.value = true;
        processDesc.value = StringConstants.panelInfoSetupFetchCompleted;
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.panel);
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForPanelInfoSetupApplyRes == 1) {
      if (rx.payload[10] == 0x83 &&
          rx.payload[12] == 0x02 &&
          panelInfoSetupApplyCommandStep == 1) {
        panelInfoSetupApplyCommandStep = 2;
        startRxTimeout();
        await bleManager.sendPanelInfoDateTimeApplyCmdPkt();
      } else if (rx.payload[10] == 0x83 &&
          rx.payload[12] == 0x02 &&
          panelInfoSetupApplyCommandStep == 2) {
        panelInfoSetupApplyCommandStep = 3;
        startRxTimeout();
        await bleManager.sendPanelInfoEventReminderDelayApplyCmdPkt();
      } else if (rx.payload[10] == 0x83 &&
          rx.payload[12] == 0x02 &&
          panelInfoSetupApplyCommandStep == 3) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForPanelInfoSetupApplyRes = 0;
        isPanelInfoSetupApplyCommandActive.value = false;
        isPanelInfoSetupApplyDone.value = true;
        isAccessKeyValid.value = true;
        processDesc.value = StringConstants.panelInfoSetupApplyCompleted;
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.panel);
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForAccessCodeSetupFetchRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'access-code-setup-fetch-response',
      );
      if (view != null && view[12] == BleConstants.command.accessCodeSetup) {
        final accessCodeIndex = accessCodeSetupFetchCommandStep - 1;
        if (accessCodeIndex >= 0 && accessCodeIndex < 8) {
          final parsed = PanelAccessLvlSetupPayload.readSetupDataFromPacket(
            view,
          );
          final updated = List<AccessCodeSetupData>.from(
            accessCodeSetupDataList.value,
          );
          updated[accessCodeIndex] = parsed;
          accessCodeSetupDataList.value = updated;
        }

        if (accessCodeSetupFetchCommandStep >= 1 &&
            accessCodeSetupFetchCommandStep < 8) {
          final nextAccessCodeNo = accessCodeSetupFetchCommandStep + 1;
          processDesc.value =
              "${StringConstants.downloadingAccessCodeOne} $nextAccessCodeNo/8";
          accessCodeSetupFetchCommandStep = nextAccessCodeNo;
          startRxTimeout();
          await bleManager.sendAccessCodeSetupFetchCmdPkt(
            accessCodeNo: nextAccessCodeNo,
          );
        } else {
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForAccessCodeSetupFetchRes = 0;
          isAccessCodeSetupFetchCommandActive.value = false;
          isAccessCodeSetupFetchDone.value = true;
          processDesc.value = StringConstants.accessCodeSetupFetchCompleted;
          _rememberLiveSystemConfigCrc(SystemConfigImageSection.access);
        }
      }
    }

    if (checkForAccessCodeSetupApplyRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'access-code-setup-apply-response',
      );
      if (view != null && view[10] == 0x83) {
        if (accessCodeSetupApplyCommandStep >= 1 &&
            accessCodeSetupApplyCommandStep < 8) {
          final nextAccessCodeNo = accessCodeSetupApplyCommandStep + 1;
          processDesc.value =
              "${StringConstants.applyingAccessCodeOne} $nextAccessCodeNo/8";
          accessCodeSetupApplyCommandStep = nextAccessCodeNo;
          startRxTimeout();
          await bleManager.sendAccessCodeSetupApplyCmdPkt(
            accessCodeNo: nextAccessCodeNo,
          );
        } else {
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForAccessCodeSetupApplyRes = 0;
          isAccessCodeSetupApplyCommandActive.value = false;
          isAccessCodeSetupApplyDone.value = true;
          processDesc.value = StringConstants.accessCodeSetupApplyCompleted;
          _rememberLiveSystemConfigCrc(SystemConfigImageSection.access);
        }
      }
    }

    if (checkForServiceDueFetchRes == 1) {
      if (rx.payload[12] == 0x18) {
        serviceDueYear.value = (rx.payload[13] << 8) | rx.payload[14];
        serviceDueMonth.value = rx.payload[15];
        serviceDueDay.value = rx.payload[16];
        serviceDueHour.value = rx.payload[17];
        serviceDueMinute.value = rx.payload[18];
        serviceDueCompany.value = extractStringFromPayload(
          rx.payload,
          startIndex: 20,
        );
        serviceDueContact.value = extractStringFromPayload(
          rx.payload,
          startIndex: 34,
        );
        serviceDueReminder.value = rx.payload[19];
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForServiceDueFetchRes = 0;
        isServiceDueFetchCommandActive.value = false;
        isAccessKeyValid.value = true;
        processDesc.value = StringConstants.serviceDueFetchCompleted;
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.panel);
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForServiceDueApplyRes == 1) {
      if (rx.payload[10] == 0x83 && rx.payload[12] == 0x02) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForServiceDueApplyRes = 0;
        isServiceDueApplyCommandActive.value = false;
        isServiceDueApplyDone.value = true;
        isAccessKeyValid.value = true;
        processDesc.value = StringConstants.serviceDueApplyCompleted;
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.panel);
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForSounderSetupFetchRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'sounder-setup-fetch-response',
      );
      if (view != null &&
          view[12] == BleConstants.command.newStructSounderCommand) {
        SounderSetupPayloadDebug.printStructs(
          view,
          label: 'SETUP_SOUNDER DOWNLOAD',
        );
        SounderSetupPayload.readAllIntoBleProcess(view, this);
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForSounderSetupFetchRes = 0;
        isSounderSetupFetchCommandActive.value = false;
        isSounderSetupFetchDone.value = true;
        processDesc.value = StringConstants.sounderSetupFetchCompleted;
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.sounders);
      }
    }

    if (checkForSounderSetupApplyRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'sounder-setup-apply-response',
      );
      if (view != null && view[10] == 0x83) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForSounderSetupApplyRes = 0;
        isSounderSetupApplyCommandActive.value = false;
        isSounderSetupApplyDone.value = true;
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.sounders);
      }
    }

    if (checkForPanelDateTimeApplyRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'panel-date-time-apply-response',
      );
      if (view != null &&
          (view[10] == BleConstants.mode.instruction.ctrl ||
              (view.length > 12 &&
                  view[12] == BleConstants.command.panelDateTime))) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForPanelDateTimeApplyRes = 0;
        isPanelDateTimeApplyCommandActive.value = false;
        isPanelDateTimeApplyDone.value = true;
        isAccessKeyValid.value = true;
        processDesc.value = StringConstants.dateTimeApplyCompleted;
      }
    }

    if (checkForSystemConfigFetchRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'system-config-fetch-response',
      );
      if (view != null &&
          view.length > SystemConfigPayload.commandOffset &&
          view[SystemConfigPayload.commandOffset] ==
              BleConstants.command.systemConfig) {
        await _onSystemConfigFetchReply(view);
      }
    }

    if (checkForSystemConfigApplyRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'system-config-apply-response',
      );
      if (view != null && view.length > 10 && view[10] == 0x83) {
        await _onSystemConfigApplyAck();
      }
    }

    if (checkForLBusSetupApplyRes == 1) {
      if (rx.payload[10] == 0x83 && rx.payload[12] == 0x02) {
        if (lBusSetupApplyCommandStep >= 1 && lBusSetupApplyCommandStep < 31) {
          final nextBusNo = lBusSetupApplyCommandStep + 1;
          processDesc.value = "${StringConstants.applyingLBus} $nextBusNo/31";
          lBusSetupApplyCommandStep = nextBusNo;
          startRxTimeout();
          await bleManager.sendLBusSetupApplyCmdPkt(lBusNo: nextBusNo);
        } else {
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForLBusSetupApplyRes = 0;
          isLBusSetupApplyCommandActive.value = false;
          isLBusSetupApplyDone.value = true;
          isAccessKeyValid.value = true;
        }
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForLBusSetupFetchRes == 1) {
      if (rx.payload[12] == 0x10) {
        final busIndex = lBusSetupFetchCommandStep - 1;
        if (busIndex >= 0 && busIndex < 31) {
          final parsed = LBusSetupData.fromPayload(rx.payload);
          final updated = List<LBusSetupData>.from(lBusSetupDataList.value);
          updated[busIndex] = parsed;
          lBusSetupDataList.value = updated;
        }

        if (lBusSetupFetchCommandStep >= 1 && lBusSetupFetchCommandStep < 31) {
          final nextBusNo = lBusSetupFetchCommandStep + 1;
          processDesc.value =
              "${StringConstants.downloadingLBus} $nextBusNo/31";
          lBusSetupFetchCommandStep = nextBusNo;
          startRxTimeout();
          await bleManager.sendLBusSetupFetchCmdPkt(lBusNo: nextBusNo);
        } else {
          enabledLBusNumbers.value = [
            for (var i = 0; i < lBusSetupDataList.value.length; i++)
              if (lBusSetupDataList.value[i].enabled == 'Yes') i + 1,
          ];

          if (enabledLBusNumbers.value.isNotEmpty) {
            lBusSetupDataFetchCommandStep = 0;
            processDesc.value =
                "${StringConstants.downloadingEnabledLBus} 1/31";
            startRxTimeout();
            await bleManager.sendLBusEnabledBusDataFetchCmdPkt(
              lBusNo: enabledLBusNumbers.value[0],
            );
          } else {
            bleManager.otaProcessState = OtaProcessState.notInUse;
            cancelOperationDeadline();
            checkForLBusSetupFetchRes = 0;
            isLBusSetupFetchCommandActive.value = false;
            isAccessKeyValid.value = true;
          }
        }
      } else if ((rx.payload[12] == 0x02 || rx.payload[12] == 0x01) &&
          lBusSetupFetchCommandStep == 31) {
        if (rx.payload[12] == 0x01) {
          if (lBusSetupDataFetchCommandStep < enabledLBusNumbers.value.length) {
            final busNo =
                enabledLBusNumbers.value[lBusSetupDataFetchCommandStep];
            final busIndex = busNo - 1;
            final existing = lBusSetupDataList.value[busIndex];
            final updated = LBusSetupData.mergeFromEnabledBusPayload(
              existing,
              rx.payload,
            );
            final list = List<LBusSetupData>.from(lBusSetupDataList.value);
            list[busIndex] = updated;
            lBusSetupDataList.value = list;
          }
        } else if (rx.payload[12] == 0x02 && rx.payload[13] == 0x14) {
          isLbusFetchHasErrors.value = true;
          lbusFetchErrors.value.add(
            (lBusSetupDataFetchCommandStep + 1).toString(),
          );
        }
        final nextIndex = lBusSetupDataFetchCommandStep + 1;
        if (nextIndex < enabledLBusNumbers.value.length) {
          lBusSetupDataFetchCommandStep = nextIndex;
          final nextBusNo = enabledLBusNumbers.value[nextIndex];
          processDesc.value =
              "${StringConstants.downloadingEnabledLBus} $nextBusNo/31";
          startRxTimeout();
          await bleManager.sendLBusEnabledBusDataFetchCmdPkt(lBusNo: nextBusNo);
        } else {
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForLBusSetupFetchRes = 0;
          isLBusSetupFetchCommandActive.value = false;
          isAccessKeyValid.value = true;
        }
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForModuleSetupFetchRes == 1) {
      if (rx.payload[12] == 0x01) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForModuleSetupFetchRes = 0;
        moduleNo.value = rx.payload[13];
        moduleEnabled.value = true;
        moduleProduct.value = extractStringFromPayload(
          rx.payload,
          startIndex: 17,
        );
        moduleId.value = rx.payload[15];
        moduleRevision.value = rx.payload[16];
        moduleHardware.value = [
          rx.payload[30],
          rx.payload[31],
          rx.payload[32],
          rx.payload[33],
        ].join('.');
        moduleFirmware.value = [
          rx.payload[34],
          rx.payload[35],
          rx.payload[36],
          rx.payload[37],
        ].join('.');
        final year = (rx.payload[38] << 8) | rx.payload[39];
        final month = rx.payload[40];
        final day = rx.payload[41];
        moduleDate.value =
            '${day.toString().padLeft(2, '0')}-${month.toString().padLeft(2, '0')}-${year.toString().padLeft(4, '0')}';
        moduleProtocol.value = rx.payload[43];
        isAccessKeyValid.value = true;
        isModuleSetupFetchCommandActive.value = false;
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForRadioSetupFetchRes == 1) {
      if (rx.payload[12] == 0x1D) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForRadioSetupFetchRes = 0;
        isRadioSetupEnabled.value = rx.payload[13] == 0x01;
        radioSetupModule.value = rx.payload[14];
        radioSetupName.value = extractStringFromPayload(
          rx.payload,
          startIndex: 20,
        );
        String radioSetupNumber = "";
        for (int i = 37; i < 45; i++) {
          radioSetupNumber = radioSetupNumber + rx.payload[i].toString();
        }

        radioSetupNo.value = radioSetupNumber;
        isRadioSetupBooted.value = rx.payload[18] == 0x01;
        isRadioSetupProgrammed.value = rx.payload[17] == 0x01;
        isRadioSetupServiced.value = rx.payload[19] == 0x01;
        isRadioSetupAdvertised.value = rx.payload[15] == 0x01;
        isRadioSetupConnected.value = rx.payload[15] == 0x01;
        isAccessKeyValid.value = true;
        isRadioSetupFetchCommandActive.value = false;
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForRadioSetupApplyRes == 1) {
      if (rx.payload[10] == 0x83) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForRadioSetupApplyRes = 0;
        isAccessKeyValid.value = true;
        isRadioSetupCommandApplyActive.value = false;
        isRadioSetupApplyDone.value = true;
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    if (checkForExtCmdApplyRes == 1) {
      final view = _acceptedSetupPayload(rx.payload, 'ext-out-apply-response');
      if (view != null && view[10] == 0x83) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForExtCmdApplyRes = 0;
        isExtOutCommandApplyActive.value = false;
        isExtOutApplyDone.value = true;
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.extOut);
      }
    }

    if (checkForInputSetupFetchRes == 1) {
      if (rx.payload.length > TsFrame.commandOffset &&
          rx.payload[TsFrame.commandOffset] == 0x06) {
        InputSetupPayloadDebug.logBleFrame(
          'RECEIVE',
          'input-setup-fetch-response',
          rx.payload,
        );
        final parsed = TsFrame.parse(rx.payload);
        if (parsed.isValid &&
            parsed.dataLength == InputSetupPayload.byteLength) {
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForInputSetupFetchRes = 0;
          isInputSetupFetchCommandActive.value = false;
          isInputSetupFetchDone.value = true;
          final config = InputSetupPayload.readFromPacket(rx.payload);
          InputSetupPayload.applyToBleProcess(config, this);
          _rememberLiveSystemConfigCrc(SystemConfigImageSection.input);
        } else {
          print(
            'TX/RX: RECEIVE: input-setup-fetch-response rejected '
            'packet (${rx.payload.length} bytes) '
            'dataLength=${parsed.dataLength} '
            'lengthOk=${parsed.lengthMatches} '
            'checksumOk=${parsed.checksumMatches} '
            'eotOk=${parsed.eotMatches}',
          );
        }
      }
    }

    if (checkForInputSetupApplyRes == 1) {
      if (rx.payload.length > TsFrame.modeOffset &&
          rx.payload[TsFrame.modeOffset] == 0x83) {
        InputSetupPayloadDebug.logBleFrame(
          'RECEIVE',
          'input-setup-apply-response',
          rx.payload,
        );
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForInputSetupApplyRes = 0;
        isInputSetupApplyActive.value = false;
        isInputSetupApplyDone.value = true;
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.input);
      }
    }

    if (checkForRelaySetupApplyRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'relay-setup-apply-response',
      );
      if (view != null && view[10] == 0x83) {
        if (relaySetupApplyCommandStep == 1) {
          processDesc.value = "${StringConstants.applyingRelay} 2/3";
          relaySetupApplyCommandStep = 2;
          startRxTimeout();
          await bleManager.sendRelaySetupApplySecondCmdPkt();
        } else if (relaySetupApplyCommandStep == 2) {
          processDesc.value = "${StringConstants.applyingRelay} 3/3";
          relaySetupApplyCommandStep = 3;
          startRxTimeout();
          await bleManager.sendRelaySetupApplyThirdCmdPkt();
        } else if (relaySetupApplyCommandStep == 3) {
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForRelaySetupApplyRes = 0;
          isRelaySetupCommandApplyActive.value = false;
          isRelaySetupApplyDone.value = true;
          _rememberLiveSystemConfigCrc(SystemConfigImageSection.relays);
        }
      }
    }

    if (checkForExtCmdFetchRes == 1) {
      final view = _acceptedSetupPayload(rx.payload, 'ext-out-fetch-response');
      if (view != null && view[12] == 0x15) {
        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        checkForExtCmdFetchRes = 0;
        isExtOutCommandFetchActive.value = false;
        isExtOutFetchDone.value = true;
        final config = ExtOutSetupPayload.readFromPacket(view);
        ExtOutSetupPayload.applyToBleProcess(config, this);
        _rememberLiveSystemConfigCrc(SystemConfigImageSection.extOut);
      }
    }

    if (checkForRelaySetupFetchRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'relay-setup-fetch-response',
      );
      if (view != null && view[12] == 0x07) {
        if (relaySetupFetchCommandStep == 1) {
          processDesc.value = "${StringConstants.downloadingRelay} 2/3";

          final config = RelaySetupPayload.readFromPacket(view);
          RelaySetupPayload.applyToBleProcess(
            config,
            this,
            0,
            applyPattern: true,
          );

          relaySetupFetchCommandStep = 2;
          startRxTimeout();
          await bleManager.sendRelaySetupFetchSecondCmdPkt();
        } else if (relaySetupFetchCommandStep == 2) {
          processDesc.value = "${StringConstants.downloadingRelay} 3/3";

          final config = RelaySetupPayload.readFromPacket(view);
          RelaySetupPayload.applyToBleProcess(
            config,
            this,
            1,
            applyPattern: true,
          );

          relaySetupFetchCommandStep = 3;
          startRxTimeout();
          await bleManager.sendRelaySetupFetchThirdCmdPkt();
        } else if (relaySetupFetchCommandStep == 3) {
          final config = RelaySetupPayload.readFromPacket(view);
          RelaySetupPayload.applyToBleProcess(
            config,
            this,
            2,
            applyPattern: true,
          );

          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForRelaySetupFetchRes = 0;
          isRelaySetupFetchCommandActive.value = false;
          isRelaySetupFetchDone.value = true;
          _rememberLiveSystemConfigCrc(SystemConfigImageSection.relays);
        }
      }
    }

    if (checkForZoneSetupApplyRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'zone-setup-apply-response',
      );
      if (view != null && view[10] == 0x83) {
        if (zoneSetupApplyCommandStep == 1) {
          processDesc.value = "${StringConstants.applyingZone} 2/3";
          zoneSetupApplyCommandStep = 2;
          startRxTimeout();
          await bleManager.sendZoneSetupApplySecondCmdPkt();
        } else if (zoneSetupApplyCommandStep == 2) {
          processDesc.value = "${StringConstants.applyingZone} 3/3";
          zoneSetupApplyCommandStep = 3;
          startRxTimeout();
          await bleManager.sendZoneSetupApplyThirdCmdPkt();
        } else if (zoneSetupApplyCommandStep == 3) {
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForZoneSetupApplyRes = 0;
          isZoneSetupCommandApplyActive.value = false;
          isZoneSetupApplyDone.value = true;
          _rememberLiveSystemConfigCrc(SystemConfigImageSection.zones);
        }
      }
    }

    if (checkForZoneSetupFetchRes == 1) {
      final view = _acceptedSetupPayload(
        rx.payload,
        'zone-setup-fetch-response',
      );
      if (view != null && view[12] == 0x04) {
        if (zoneSetupFetchCommandStep == 1) {
          processDesc.value = "${StringConstants.downloadingZone} 2/3";
          final config = ZoneSetupPayload.readFromPacket(view);
          ZoneSetupPayload.applyToBleProcess(config, this, 0);
          zoneSetupFetchCommandStep = 2;
          startRxTimeout();
          await bleManager.sendZoneSetupFetchSecondCmdPkt();
        } else if (zoneSetupFetchCommandStep == 2) {
          processDesc.value = "${StringConstants.downloadingZone} 3/3";
          final config = ZoneSetupPayload.readFromPacket(view);
          ZoneSetupPayload.applyToBleProcess(config, this, 1);
          zoneSetupFetchCommandStep = 3;
          startRxTimeout();
          await bleManager.sendZoneSetupFetchThirdCmdPkt();
        } else if (zoneSetupFetchCommandStep == 3) {
          final config = ZoneSetupPayload.readFromPacket(view);
          ZoneSetupPayload.applyToBleProcess(config, this, 2);
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForZoneSetupFetchRes = 0;
          isZoneSetupFetchCommandActive.value = false;
          isZoneSetupFetchDone.value = true;
          _rememberLiveSystemConfigCrc(SystemConfigImageSection.zones);
        }
      }
    }

    if (checkForCtrlCmdRsp == 1) {
      if (rx.payload[3] == 0x03 && nackRetryCount < 3) {
        Get.find<BleLogController>().restartNetworkFlow();
      } else if (rx.payload[10] == 0x83) {
        isAccessKeyValid.value = true;
        if (isSessionAccessCodeValidationOnly) {
          isSessionAccessCodeValidationOnly = false;
          bleManager.otaProcessState = OtaProcessState.notInUse;
          cancelOperationDeadline();
          checkForCtrlCmdRsp = 0;
          cancelRxTimeout();
          processDesc.value = "";
        } else {
          checkForCtrlCmdRsp = 2;
          logStartingTime = DateTime.now();
          startRxTimeout();
          await bleManager.sendPollPacket();
        }
      } else if (nackRetryCount == 3) {
        isOtaCompleted = true;
        processNextOtaFrame = false;

        bleManager.otaProcessState = OtaProcessState.notInUse;
        cancelOperationDeadline();
        cancelRxTimeout();
      } else {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    } else if (checkForCtrlCmdRsp == 2) {
      receivedPollCount++;
      int rxLastEvtLogNum =
          rx.payload[19] |
          (rx.payload[18] << 8) |
          (rx.payload[17] << 16) |
          (rx.payload[16] << 24);

      processDesc.value = "";

      if (rxLastEvtLogNum != 0) {
        validEventLogNum++;
        validEventLogCount.value = validEventLogNum;
        try {
          LogModel? parsedLog = _parseEventLogFromPayload(
            rx.payload,
            rxLastEvtLogNum,
          );
          if (parsedLog != null && parsedLog.eventId != "0") {
            isValidLogRecieved.value = true;
            final currentLogs = List<LogModel>.from(validEventLogs.value);
            currentLogs.add(parsedLog);
            validEventLogs.value = currentLogs;
          }
        } catch (_) {}
      }

      if (rx.payload[12] == 0x02) {
        read1000Logs++;
        read1000LogsCount.value = read1000Logs;
      }

      if (read1000Logs != 1000) {
        startRxTimeout();
        await bleManager.sendPollPacket();
      }
    }

    processNextOtaFrame = true;

    if (read1000Logs >= 1000 && !isOtaCompleted) {
      isOtaCompleted = true;
      processNextOtaFrame = false;

      bleManager.otaProcessState = OtaProcessState.notInUse;
      cancelOperationDeadline();
      cancelRxTimeout();

      processDesc.value = "";

      logEndTime = DateTime.now();

      await bleManager.sendStopCntrlCmdPkt();
      return;
    }
  }

  void setIfChanged(ValueNotifier<double> notifier, double newValue) {
    if (notifier.value != newValue) {
      notifier.value = newValue;
    }
  }

  void updateNotifiers(AdcValues adc) {
    for (var index = 0; index < AdcValues.labels.length; index++) {
      setIfChanged(adcSenseValues[index], adc.values[index]);
    }
    _persistDiagnosticCache(adc);
  }

  void _persistDiagnosticCache(AdcValues adc) {
    final id =
        bleManager.selectedDevice?.id ?? bleManager.connectedDeviceId.value;
    if (id.isEmpty) return;
    PeripheralSetupCache.saveDiagnosticSetup(id, adc.toCache());
  }

  /// Sends command `0x0F` with payload 1 in request setup mode, then listens
  /// for command `0x10` until [stopLiveEvents] sends payload 2.
  /// [keepLogs] leaves the rows already shown, so a resume appends to them.
  Future<bool> beginLiveEvents({bool keepLogs = false}) async {
    if (!bleManager.isConnected) return false;

    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    _cancelNewEventLogPacketTimeout();
    newEventLogPhase = NewEventLogPhase.idle;
    _newEventLogFetchOutstanding = false;
    _newEventLogPacketRetries = 0;
    _liveEventStartTimer?.cancel();
    cancelRxTimeout();
    bleManager.currentOperationMode = BleOperationMode.liveEventsRetrieval;
    bleManager.otaProcessState = OtaProcessState.notInUse;
    bleManager.bleCurrentState = BleStates.PROCESS_PANEL_LIVE_EVENTS_READ;
    bleManager.bleStateMachineState = BleStates.PROCESS_PANEL_LIVE_EVENTS_READ;
    checkForLiveEventsRetrievalRes = 0;
    if (!keepLogs) {
      validEventLogNum = 0;
      validEventLogCount.value = 0;
      validEventLogs.value = <LogModel>[];
      isValidLogRecieved.value = false;
    }
    processDesc.value = '';
    final int generation = ++_liveEventGeneration;
    liveEventPhase = LiveEventPhase.waitStartAck;
    liveEventRunning.value = true;
    BleSessionIdlePolicy.suppressIdleDisconnect.value = true;
    _armLiveEventStartTimeout();
    try {
      await _sendLiveEventAction(BleConstants.command.liveEventActionStart);
    } catch (_) {
      if (generation == _liveEventGeneration &&
          liveEventPhase == LiveEventPhase.waitStartAck) {
        await _failLiveEventStart(StringConstants.deviceNotResponding);
      }
      return false;
    }
    if (generation != _liveEventGeneration) return false;
    return liveEventPhase != LiveEventPhase.idle;
  }

  Future<void> stopLiveEvents() {
    final Future<void>? inFlight = _liveEventStopInFlight;
    if (inFlight != null) return inFlight;
    if (liveEventPhase == LiveEventPhase.idle) {
      BleSessionIdlePolicy.suppressIdleDisconnect.value = false;
      return Future<void>.value();
    }
    final Future<void> stop = _stopLiveEventsBody();
    _liveEventStopInFlight = stop;
    return stop.whenComplete(() {
      if (identical(_liveEventStopInFlight, stop)) {
        _liveEventStopInFlight = null;
      }
    });
  }

  Future<void> _stopLiveEventsBody() async {
    _liveEventGeneration++;
    liveEventPhase = LiveEventPhase.idle;
    liveEventRunning.value = false;
    _liveEventStartTimer?.cancel();
    _liveEventStartTimer = null;
    _liveEventDemoTimer?.cancel();
    _liveEventDemoTimer = null;
    final bool demo = _liveEventDemo;
    _liveEventDemo = false;
    cancelRxTimeout();
    BleSessionIdlePolicy.suppressIdleDisconnect.value = false;
    bleManager.otaProcessState = OtaProcessState.notInUse;
    if (demo || !bleManager.isConnected) return;
    try {
      await _sendLiveEventAction(BleConstants.command.liveEventActionEnd);
    } catch (_) {}
  }

  Future<void> _sendLiveEventAction(int action) {
    final Future<void> write = _liveEventWrites.then((_) {
      return bleManager.sendLiveEventBoundaryCmd(action);
    });
    _liveEventWrites = write.then<void>(
      (void _) {},
      onError: (Object _) => Future<void>.value(),
    );
    return write;
  }

  void _armLiveEventStartTimeout() {
    _liveEventStartTimer?.cancel();
    _liveEventStartTimer = Timer(const Duration(seconds: 15), () {
      if (liveEventPhase != LiveEventPhase.waitStartAck) return;
      unawaited(_failLiveEventStart(StringConstants.deviceNotResponding));
    });
  }

  Future<void> _failLiveEventStart(String message) async {
    await stopLiveEvents();
    processDesc.value = message;
  }

  void _enterLiveEventListen() {
    if (liveEventPhase == LiveEventPhase.listening) return;
    liveEventPhase = LiveEventPhase.listening;
    _liveEventStartTimer?.cancel();
    _liveEventStartTimer = null;
    cancelRxTimeout();
    processDesc.value = '';
  }

  Future<void> _handleLiveEventFrame(BleRxFrame rx) async {
    final TsFrameView parsed = TsFrame.parse(rx.payload);
    if (!parsed.isValid || rx.payload.length <= TsFrame.commandOffset) return;

    final int mode = rx.payload[TsFrame.modeOffset];
    final int command = rx.payload[TsFrame.commandOffset];

    if (liveEventPhase == LiveEventPhase.waitStartAck) {
      if (command == BleConstants.command.liveEventData) {
        _enterLiveEventListen();
        _appendLiveEventRecords(parsed);
        return;
      }
      final String? reject = _liveEventRejectMessage(parsed, mode, command);
      if (reject != null) {
        InputSetupPayloadDebug.logBleFrame(
          'RECEIVE',
          'live-event-start rejected $reject',
          rx.payload,
        );
        await _failLiveEventStart(reject);
        return;
      }
      if (_isLiveEventStartAck(mode, command)) {
        InputSetupPayloadDebug.logBleFrame(
          'RECEIVE',
          'live-event-start-ack',
          rx.payload,
        );
        _enterLiveEventListen();
      }
      return;
    }

    if (command != BleConstants.command.liveEventData) return;
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      'live-event-data bytes=${parsed.data.length}',
      rx.payload,
    );
    _appendLiveEventRecords(parsed);
  }

  String? _liveEventRejectMessage(TsFrameView parsed, int mode, int command) {
    if (parsed.data.isEmpty) return null;
    final bool statusMode =
        mode == BleConstants.mode.instruction.dbStatus ||
        mode == BleConstants.mode.request.dbStatus;
    final bool boundary =
        command == BleConstants.command.liveEvent &&
        (statusMode || mode == BleConstants.mode.instruction.ctrl);
    final bool genericCtrl = mode == BleConstants.mode.instruction.ctrl;
    if (!boundary && !genericCtrl) return null;
    return _ctrlStatusMessage(parsed.data[0]);
  }

  bool _isLiveEventStartAck(int mode, int command) {
    if (mode == BleConstants.mode.instruction.ctrl) return true;
    final bool statusMode =
        mode == BleConstants.mode.instruction.dbStatus ||
        mode == BleConstants.mode.request.dbStatus;
    return statusMode && command == BleConstants.command.liveEvent;
  }

  void _appendLiveEventRecords(TsFrameView parsed) {
    final List<LogModel> logs = EventLogRecordParser.parsePayload(parsed.data);
    if (logs.isEmpty) return;
    final List<LogModel> next = List<LogModel>.from(validEventLogs.value)
      ..addAll(logs);
    validEventLogs.value = next;
    validEventLogNum = next.length;
    validEventLogCount.value = next.length;
    isValidLogRecieved.value = true;
  }

  /// Rebuilds the pre-length-field layout so readers still see network at
  /// byte 6 and command data at byte 13.
  List<int> _legacyCommandDataPayload(List<int> payload, TsFrameView parsed) {
    return TsFrame.legacyCommandDataPayload(payload, parsed);
  }

  /// Accepts a variable-length setup reply and returns the old field layout.
  List<int>? _acceptedSetupPayload(List<int> payload, String name) {
    final parsed = TsFrame.parse(payload);
    InputSetupPayloadDebug.logBleFrame('RECEIVE', name, payload);
    if (!parsed.isValid) {
      print(
        'TX/RX: RECEIVE: $name rejected '
        'packet (${payload.length} bytes) '
        'dataLength=${parsed.dataLength} '
        'lengthOk=${parsed.lengthMatches} '
        'checksumOk=${parsed.checksumMatches} '
        'eotOk=${parsed.eotMatches}',
      );
      return null;
    }
    return _legacyCommandDataPayload(payload, parsed);
  }

  String extractStringFromPayload(List<int> payload, {int startIndex = 25}) {
    if (startIndex < 0 || startIndex >= payload.length) {
      return '';
    }
    final int declared = payload[startIndex];
    final int stringStart = startIndex + 1;
    final int endExclusive = stringStart + declared;
    if (declared < 0 || endExclusive > payload.length) {
      return '';
    }
    if (declared == 0) {
      return '';
    }
    final List<int> stringBytes = payload.sublist(stringStart, endExclusive);
    try {
      return utf8.decode(stringBytes);
    } catch (e) {
      return '';
    }
  }

  /// USB sessions take the name and panel id from `st_module_id_data_def`.
  /// BLE keeps the advertised name and does not use this reply for identity.
  void _applyUsbModuleIdentity(ModuleIdDataDef config) {
    final name = config.moduleName.trim();
    final panelId = config.panelId.trim();
    if (name.isNotEmpty) {
      receivedPanelName.value = name;
    }
    if (panelId.isNotEmpty) {
      receivedPanelId.value = panelId;
    }
    receivedHardwareVersion.value =
        '${config.hdwMajor}.${config.hdwMinor}.${config.hdwOption}.${config.hdwVrsn}';
    receivedFirmwareVersion.value =
        '${config.swMajor}.${config.swMinor}.${config.swRelease}.${config.swBuild}';
    receivedFirmwareDate.value =
        '${config.swDay.toString().padLeft(2, '0')}-'
        '${config.swMonth.toString().padLeft(2, '0')}-'
        '${config.swYear}';
    receivedProtocolVersion.value = config.swProtocol.toString();
    _persistPanelNetworkSnapshotIfConnected();
  }

  void _applyNetworkPacketVersionFields(List<int> payload) {
    const int startIndex = 16;
    if (startIndex >= payload.length) return;
    final int declared = payload[startIndex];
    final int nameEnd = startIndex + 1 + declared;
    if (declared < 0 || nameEnd > payload.length) return;
    int off = nameEnd;
    if (off < payload.length && payload[off] == 0x20) {
      off++;
    }
    if (off + 14 > payload.length) {
      return;
    }
    receivedHardwareVersion.value =
        '${payload[off]}.${payload[off + 1]}.${payload[off + 2]}.${payload[off + 3]}';
    receivedFirmwareVersion.value =
        '${payload[off + 4]}.${payload[off + 5]}.${payload[off + 6]}.${payload[off + 7]}';
    final int year = (payload[off + 8] << 8) | payload[off + 9];
    final int month = payload[off + 10];
    final int day = payload[off + 11];
    receivedFirmwareDate.value =
        '${day.toString().padLeft(2, '0')}-${month.toString().padLeft(2, '0')}-$year';
    final int proto = (payload[off + 12] << 8) | payload[off + 13];
    receivedProtocolVersion.value = proto.toString();
  }

  void _persistPanelNetworkSnapshotIfConnected() {
    final panelId = receivedPanelId.value.trim();
    final deviceId =
        panelId.isNotEmpty ? panelId : connectedDeviceId.value.trim();
    if (deviceId.isEmpty) return;

    final advertised = bleManager.selectedDevice?.name.trim() ?? '';
    final snapshot = {
      'receivedPanelName': receivedPanelName.value,
      'advertisedPanelName': advertised,
      'hardwareVersion': receivedHardwareVersion.value,
      'firmwareVersion': receivedFirmwareVersion.value,
      'firmwareDate': receivedFirmwareDate.value,
      'protocolVersion': receivedProtocolVersion.value,
    };

    unawaited(
      PeripheralSetupCache.savePanelNetworkSnapshot(deviceId, snapshot),
    );

    final mirrorId = BleNameUtils.parseTechnoswitchPanelId(advertised);
    if (mirrorId != null && mirrorId.isNotEmpty && mirrorId != deviceId) {
      unawaited(
        PeripheralSetupCache.savePanelNetworkSnapshot(mirrorId, snapshot),
      );
    }
  }

  void prepareSystemConfigTransfer({bool previewOnly = false}) {
    resetProcessSounderSetupState();
    systemConfigPreviewOnly = previewOnly;
    if (previewOnly) previewSystemConfigBytes = null;
    checkForZoneSetupFetchRes = 0;
    checkForZoneSetupApplyRes = 0;
    checkForInputSetupApplyRes = 0;
    checkForExtCmdFetchRes = 0;
    checkForExtCmdApplyRes = 0;
    checkForPanelPropertiesFetchRes = 0;
    checkForPanelPropertiesApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    systemConfigWaitingForInfo = false;
    systemConfigChunkCount = 0;
    systemConfigTotalSize = 0;
    systemConfigSequence = 0;
    systemConfigExpectedChunkSize = 0;
    systemConfigChunkBytes = 0;
    systemConfigFilled = 0;
    systemConfigAssembly = Uint8List(0);
    systemConfigPushChunks = <Uint8List>[];
    systemConfigApplyEndSent = false;
    isSystemConfigFetchDone.value = false;
    isSystemConfigApplyDone.value = false;
  }

  Future<void> _onSystemConfigFetchReply(List<int> payload) async {
    try {
      if (systemConfigWaitingForInfo) {
        final info = SystemConfigPayload.readInfo(payload);
        systemConfigChunkCount = info.chunkCount;
        systemConfigTotalSize = info.totalSize;
        systemConfigWaitingForInfo = false;
        systemConfigSequence = 0;
        systemConfigFilled = 0;
        systemConfigAssembly = Uint8List(info.totalSize);
        print(
          'SYSTEM_CONFIG info count=${info.chunkCount} size=${info.totalSize}',
        );
        if (info.totalSize == 0) {
          _failSystemConfigTransfer(StringConstants.systemConfigSizeMismatch);
          return;
        }
        await bleManager.ensureSystemConfigMtu();
        systemConfigChunkBytes = bleManager.systemConfigPullChunkBytes();
        print(
          'SYSTEM_CONFIG pull chunk=$systemConfigChunkBytes '
          'mtu=${bleManager.negotiatedAttMtu}',
        );
        if (systemConfigChunkBytes <= 0) {
          _failSystemConfigTransfer(StringConstants.deviceNotResponding);
          return;
        }
        await _requestNextSystemConfigChunk();
        return;
      }

      final size = systemConfigExpectedChunkSize;
      final slice = SystemConfigPayload.readPullChunk(payload, size);
      if (systemConfigFilled + size > systemConfigAssembly.length) {
        _failSystemConfigTransfer(StringConstants.systemConfigSizeMismatch);
        return;
      }
      systemConfigAssembly.setRange(
        systemConfigFilled,
        systemConfigFilled + size,
        slice,
      );
      systemConfigFilled += size;
      systemConfigSequence += 1;

      if (systemConfigFilled >= systemConfigTotalSize) {
        _completeSystemConfigFetch();
        return;
      }
      await _requestNextSystemConfigChunk();
    } catch (_) {
      _failSystemConfigTransfer(StringConstants.deviceNotResponding);
    }
  }

  Future<void> _requestNextSystemConfigChunk() async {
    final size = SystemConfigPayload.pullChunkSizeFor(
      systemConfigTotalSize,
      systemConfigSequence,
      chunkBytes: systemConfigChunkBytes,
    );
    if (size == 0) {
      _failSystemConfigTransfer(StringConstants.systemConfigSizeMismatch);
      return;
    }
    final steps = SystemConfigPayload.pullStepCount(
      systemConfigTotalSize,
      chunkBytes: systemConfigChunkBytes,
    );
    processDesc.value =
        '${StringConstants.downloadingSystemConfig} ${systemConfigSequence + 1}/$steps';
    startOtherPacketsRxTimeout(timeout: const Duration(seconds: 15));
    startRxTimeout();
    await bleManager.sendSystemConfigPullChunk();
  }

  void _completeSystemConfigFetch() {
    if (systemConfigAssembly.length != SystemConfigDef.byteLength) {
      print(
        'SYSTEM_CONFIG size mismatch panel=${systemConfigAssembly.length} app=${SystemConfigDef.byteLength}',
      );
      _failSystemConfigTransfer(StringConstants.systemConfigSizeMismatch);
      return;
    }
    try {
      if (!SystemConfigDef.hasMatchingCrc(systemConfigAssembly)) {
        final calculated = SystemConfigDef.crc16Ccitt(
          Uint8List.sublistView(
            systemConfigAssembly,
            0,
            SystemConfigDef.byteLength - SystemConfigDef.crcLength,
          ),
        );
        final stored = SystemConfigDef.readStoredCrc(systemConfigAssembly);
        print(
          'SYSTEM_CONFIG crc mismatch calculated=${calculated.toRadixString(16)} stored=${stored.toRadixString(16)}',
        );
        _failSystemConfigTransfer(StringConstants.systemConfigCrcMismatch);
        return;
      }
      final config = SystemConfigDef.fromBytes(systemConfigAssembly);
      if (systemConfigPreviewOnly) {
        previewSystemConfigBytes = Uint8List.fromList(systemConfigAssembly);
      } else {
        SystemConfigPayload.applyToBleProcess(config, this);
      }
    } catch (_) {
      _failSystemConfigTransfer(StringConstants.systemConfigSizeMismatch);
      return;
    }
    checkForSystemConfigFetchRes = 0;
    isSystemConfigFetchCommandActive.value = false;
    systemConfigWaitingForInfo = false;
    cancelRxTimeout();
    cancelOperationDeadline();
    bleManager.otaProcessState = OtaProcessState.notInUse;
    processDesc.value = StringConstants.systemConfigFetchCompleted;
    isSystemConfigFetchDone.value = true;
    if (!systemConfigPreviewOnly) {
      _rememberSystemConfigImage(systemConfigAssembly);
    }
    systemConfigPreviewOnly = false;
  }

  Future<void> _onSystemConfigApplyAck() async {
    final next = systemConfigSequence + 1;
    if (next >= systemConfigChunkCount) {
      if (!systemConfigApplyEndSent) {
        systemConfigApplyEndSent = true;
        SystemConfigPayloadDebug.printSentStructs(systemConfigPushChunks);
        await bleManager.sendSystemConfigApplyEnd();
      }
      _completeSystemConfigApply();
      return;
    }
    systemConfigSequence = next;
    processDesc.value =
        '${StringConstants.applyingSystemConfig} ${next + 1}/$systemConfigChunkCount';
    startOtherPacketsRxTimeout(timeout: const Duration(seconds: 15));
    startRxTimeout();
    await bleManager.sendSystemConfigPushChunk(next);
  }

  void _completeSystemConfigApply() {
    checkForSystemConfigApplyRes = 0;
    isSystemConfigApplyCommandActive.value = false;
    cancelRxTimeout();
    cancelOperationDeadline();
    bleManager.otaProcessState = OtaProcessState.notInUse;
    processDesc.value = StringConstants.systemConfigApplyCompleted;
    isSystemConfigApplyDone.value = true;
    final sent = _sentSystemConfigBytes();
    if (sent != null) _rememberSystemConfigImage(sent);
  }

  Uint8List? _sentSystemConfigBytes() {
    if (systemConfigPushChunks.isEmpty) return null;
    final total = systemConfigPushChunks.fold<int>(
      0,
      (sum, chunk) => sum + chunk.length,
    );
    if (total < SystemConfigDef.byteLength) return null;
    final bytes = Uint8List(total);
    var offset = 0;
    for (final chunk in systemConfigPushChunks) {
      bytes.setRange(offset, offset + chunk.length, chunk);
      offset += chunk.length;
    }
    return bytes;
  }

  void _rememberSystemConfigImage(Uint8List image) {
    final bytes = SystemConfigDef.withStoredCrc(image);
    retainedSystemConfigBytes = bytes;
    retainedSystemConfig = SystemConfigDef.fromBytes(bytes);
    _systemConfigCrcTail = _systemConfigCrcTail.then((_) async {
      try {
        await _saveSystemConfigImage(bytes);
      } catch (error) {
        debugPrint('SYSTEM_CONFIG crc save skipped: $error');
      }
    });
  }

  /// Splices the live bytes for [section] into the stored image and saves the
  /// new CRC. Loads the image from the last full transfer when this process
  /// does not still have it.
  void _rememberLiveSystemConfigCrc(SystemConfigImageSection section) {
    _systemConfigCrcTail = _systemConfigCrcTail.then((_) async {
      try {
        await _refreshLiveSystemConfigCrc(section);
      } catch (error) {
        debugPrint('SYSTEM_CONFIG crc refresh skipped: $error');
      }
    });
  }

  Future<void> _refreshLiveSystemConfigCrc(
    SystemConfigImageSection section,
  ) async {
    retainedSystemConfigBytes ??= await _loadSystemConfigImage();
    final base = retainedSystemConfigBytes;
    if (base == null) {
      debugPrint('SYSTEM_CONFIG crc refresh skipped: no stored image');
      return;
    }
    final bytes = SystemConfigPayload.spliceLiveSection(base, this, section);
    retainedSystemConfigBytes = bytes;
    retainedSystemConfig = SystemConfigDef.fromBytes(bytes);
    await _saveSystemConfigImage(bytes);
    debugPrint(
      'SYSTEM_CONFIG crc refresh '
      'section=${section.name} '
      'stored=${SystemConfigDef.readStoredCrc(bytes).toRadixString(16)}',
    );
  }

  Future<Uint8List?> _loadSystemConfigImage() async {
    final device = bleManager.selectedDevice;
    final deviceId = device?.id ?? bleManager.connectedDeviceId.value;
    if (deviceId.trim().isEmpty) return null;
    return SystemConfigCrcStore.loadImage(
      primaryDeviceId: deviceId,
      canonicalPanelId: receivedPanelId.value,
      bleName: device?.name,
    );
  }

  Future<void> _saveSystemConfigImage(Uint8List bytes) async {
    final device = bleManager.selectedDevice;
    final deviceId = device?.id ?? bleManager.connectedDeviceId.value;
    if (deviceId.trim().isEmpty) return;
    await SystemConfigCrcStore.save(
      crc: SystemConfigDef.readStoredCrc(bytes),
      primaryDeviceId: deviceId,
      canonicalPanelId: receivedPanelId.value,
      bleName: device?.name,
      image: bytes,
    );
  }

  bool _isBulkTransferCommand(List<int> payload) {
    if (payload.length <= TsFrame.commandOffset) return false;
    final int command = payload[TsFrame.commandOffset];
    return command == BleConstants.command.newEventLogStart ||
        command == BleConstants.command.newEventLogFetch ||
        command == BleConstants.command.newEventLogEnd;
  }

  bool _isInstructionCtrlStartReply() {
    return newEventLogPhase == NewEventLogPhase.waitStart &&
        (_bulkTransferKind == BleConstants.command.transferFirmwareUpgrade ||
            _bulkTransferKind ==
                BleConstants.command.transferSystemConfigUpload);
  }

  /// First payload byte of a control reply (`mode` `0x83`). Valid access
  /// (`0x02`) and any other value stay on the normal path. The reject codes
  /// stop the command.
  String? _ctrlStatusError(List<int> payload) {
    final int? status;
    final parsed = TsFrame.parse(payload);
    if (parsed.isValid &&
        payload.length > TsFrame.modeOffset &&
        parsed.data.isNotEmpty &&
        _ctrlStatusByte(payload[TsFrame.modeOffset], parsed.data.length)) {
      status = parsed.data[0];
    } else if (payload.length > 13 &&
        payload[10] == BleConstants.mode.instruction.ctrl) {
      status = payload[13];
    } else {
      return null;
    }

    return _ctrlStatusMessage(status);
  }

  /// Control replies use mode `0x83`. A one-byte reply in request mode `0x03`
  /// is the same status. Longer request-mode bodies are transfer sizes.
  bool _ctrlStatusByte(int mode, int dataLength) {
    if (mode == BleConstants.mode.instruction.ctrl) return true;
    return mode == BleConstants.mode.request.ctrl && dataLength == 1;
  }

  String? _ctrlStatusMessage(int status) {
    if (status == BleConstants.ctrlStatus.ack) return null;
    if (status == BleConstants.ctrlStatus.invalidKey) {
      return StringConstants.ctrlInvalidKey;
    }
    if (status == BleConstants.ctrlStatus.invalidCmd) {
      return StringConstants.ctrlInvalidCommand;
    }
    if (status == BleConstants.ctrlStatus.invalidPacket) {
      return StringConstants.ctrlInvalidPacket;
    }
    if (status == BleConstants.ctrlStatus.accessDenied) {
      return StringConstants.ctrlAccessDenied;
    }
    if (status == BleConstants.ctrlStatus.bleWorking) {
      return StringConstants.ctrlBleWorking;
    }
    if (status == BleConstants.ctrlStatus.usbWorking) {
      return StringConstants.ctrlUsbWorking;
    }
    return null;
  }

  bool _accessKeyGranted(int status, int level) {
    return status == BleConstants.ctrlStatus.validAccess &&
        (level == BleConstants.accessKeyLevel.level2 ||
            level == BleConstants.accessKeyLevel.level3 ||
            level == BleConstants.accessKeyLevel.level4);
  }

  /// `null` means the reply is not a final failure. Level is read only after
  /// a valid-access status.
  String? _accessKeyFailureMessage(int status, int level) {
    if (status == BleConstants.ctrlStatus.validAccess) {
      if (level == BleConstants.accessKeyLevel.wrong) {
        return StringConstants.wrongPassword;
      }
      return null;
    }
    return _ctrlStatusMessage(status);
  }

  void _failAccessKey(String message) {
    cancelAccessKeyPollDeadline();
    clearSessionAccessCode();
    resetProcessState();
    processDesc.value = message;
    isAccessKeyValid.value = false;
  }

  void _rejectCtrlMessage(String message, {required bool invalidKey}) {
    final bool duringAccessKey =
        isSessionAccessCodeValidationOnly ||
        checkForAccessKeyCmdRsp == 1 ||
        bleManager.otaProcessState == OtaProcessState.sendAccessKeyPacket;
    final bool firmwareTransfer =
        newEventLogPhase != NewEventLogPhase.idle &&
        _bulkTransferKind == BleConstants.command.transferFirmwareUpgrade;
    final bool configTransfer =
        isSystemConfigFetchCommandActive.value ||
        isSystemConfigApplyCommandActive.value ||
        (newEventLogPhase != NewEventLogPhase.idle &&
            (_bulkTransferKind ==
                    BleConstants.command.transferSystemConfigDownload ||
                _bulkTransferKind ==
                    BleConstants.command.transferSystemConfigUpload));
    final bool eventLogTransfer =
        newEventLogPhase != NewEventLogPhase.idle &&
        _bulkTransferKind == BleConstants.command.transferEventLog;
    if (firmwareTransfer) {
      _failFirmwareUpgrade(message);
    } else if (configTransfer) {
      _failSystemConfigTransfer(message);
    } else if (eventLogTransfer) {
      _abortNewEventLogFetch(message: message);
    } else {
      resetProcessState();
      bleManager.otaProcessState = OtaProcessState.notInUse;
      isNetworkPacketProcess.value = false;
      processDesc.value = message;
      maxOtherPacketsRetriesReached.value = true;
    }
    if (invalidKey || duringAccessKey) {
      clearSessionAccessCode();
      isSessionAccessCodeValidationOnly = false;
      processDesc.value = message;
      isAccessKeyValid.value = false;
      maxOtherPacketsRetriesReached.value = true;
    }
  }

  void _failSystemConfigTransfer(String message) {
    isSystemConfigFetchCommandActive.value = false;
    isSystemConfigApplyCommandActive.value = false;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    systemConfigWaitingForInfo = false;
    newEventLogPhase = NewEventLogPhase.idle;
    _newEventLogFetchOutstanding = false;
    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    _cancelNewEventLogPacketTimeout();
    cancelRxTimeout();
    cancelOperationDeadline();
    bleManager.otaProcessState = OtaProcessState.notInUse;
    processDesc.value = message;
    maxOtherPacketsRetriesReached.value = true;
  }

  /// Drops an in-progress event-log or firmware transfer so the next session
  /// starts idle, the same way a process restart does.
  void abortInterruptedTransfer() {
    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    _cancelNewEventLogPacketTimeout();
    _firmwareCompleteTimer?.cancel();
    _firmwareCompleteTimer = null;

    newEventLogPhase = NewEventLogPhase.idle;
    _newEventLogFetchOutstanding = false;
    _bulkTransferKind = BleConstants.command.transferEventLog;
    _firmwarePackets = const <FirmwarePacket>[];
    _firmwarePacketIndex = 0;
    _firmwareImageBytes = null;
    _firmwareChunkWrittenAt = null;
    _firmwareChunkGapStartedAt = null;
    _firmwareProgress = null;

    final Completer<void>? upgrade = _firmwareUpgradeCompleter;
    _firmwareUpgradeCompleter = null;
    if (upgrade != null && !upgrade.isCompleted) {
      upgrade.completeError(Exception(StringConstants.deviceNotConnected));
    }
    final Completer<void>? confirm = _firmwareCompleteCompleter;
    _firmwareCompleteCompleter = null;
    if (confirm != null && !confirm.isCompleted) {
      confirm.completeError(Exception(StringConstants.deviceNotConnected));
    }
  }

  void resetProcessState() {
    abortInterruptedTransfer();
    isSessionAccessCodeValidationOnly = false;
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;
    checkForNetworkPacketRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForExtCmdApplyRes = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForInputSetupFetchRes = 0;
    checkForInputSetupApplyRes = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    checkForZoneSetupFetchRes = 0;
    checkForZoneSetupApplyRes = 0;
    checkForRadioSetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForModuleSetupFetchRes = 0;
    isExtOutApplyButtonActive.value = true;
    _clearLeftoverSetupOperationFlags();
    checkForLBusSetupFetchRes = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForServiceDueApplyRes = 0;
    checkForPanelPropertiesFetchRes = 0;
    checkForPanelPropertiesApplyRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;
    checkForCtrlCmdRsp = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    resetNetworkFlowRestartCount();
    _networkFlowFailureHandling = false;

    logStartingTime = null;
    logEndTime = null;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
    cancelAccessKeyPollDeadline();

    validEventLogCount.value = 0;
    read1000LogsCount.value = 0;
    validEventLogs.value = [];
    isValidLogRecieved.value = false;
    panelName.value = "";
  }

  void resetProcessExtOutState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupApplyRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForRadioSetupFetchRes = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForModuleSetupFetchRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForLBusSetupFetchRes = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;
    checkForExtCmdApplyRes = 0;
    isExtOutFetchDone.value = false;
    isExtOutApplyDone.value = false;
    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessInputSetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;
    isInputSetupFetchDone.value = false;
    isInputSetupApplyDone.value = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForInputSetupApplyRes = 0;
    checkForAccessKeyCmdRsp = 0;
    checkForRadioSetupFetchRes = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForModuleSetupFetchRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForLBusSetupFetchRes = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessRelaySetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRadioSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    relaySetupFetchCommandStep = 0;
    relaySetupApplyCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    isRelaySetupFetchDone.value = false;
    isRelaySetupApplyDone.value = false;
    checkForRadioSetupApplyRes = 0;
    checkForModuleSetupFetchRes = 0;
    checkForLBusSetupFetchRes = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessPanelDateTimeState() {
    checkForPanelDateTimeApplyRes = 0;
    isPanelDateTimeApplyDone.value = false;
    processDesc.value = "";
    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;
    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;
    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;
    cancelOperationDeadline();
  }

  void resetProcessZoneSetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    checkForRadioSetupFetchRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    relaySetupFetchCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForModuleSetupFetchRes = 0;
    checkForLBusSetupFetchRes = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;
    checkForZoneSetupFetchRes = 0;
    checkForZoneSetupApplyRes = 0;
    zoneSetupFetchCommandStep = 0;
    zoneSetupApplyCommandStep = 0;
    isZoneSetupFetchDone.value = false;
    isZoneSetupApplyDone.value = false;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessRadioSetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForRadioSetupFetchRes = 0;
    relaySetupFetchCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForModuleSetupFetchRes = 0;
    checkForLBusSetupFetchRes = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessModuleSetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForRadioSetupFetchRes = 0;
    relaySetupFetchCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForLBusSetupFetchRes = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessLBusSetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForRadioSetupFetchRes = 0;
    relaySetupFetchCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForLBusSetupFetchRes = 0;
    lBusSetupFetchCommandStep = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessSounderSetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForRadioSetupFetchRes = 0;
    relaySetupFetchCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForLBusSetupFetchRes = 0;
    lBusSetupFetchCommandStep = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessServiceDueState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForRadioSetupFetchRes = 0;
    relaySetupFetchCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForLBusSetupFetchRes = 0;
    lBusSetupFetchCommandStep = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessAccessCodeSetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForRadioSetupFetchRes = 0;
    relaySetupFetchCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForLBusSetupFetchRes = 0;
    lBusSetupFetchCommandStep = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessPanelInfoSetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForRadioSetupFetchRes = 0;
    relaySetupFetchCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForLBusSetupFetchRes = 0;
    lBusSetupFetchCommandStep = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessGeneralModuleSetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForRadioSetupFetchRes = 0;
    relaySetupFetchCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForLBusSetupFetchRes = 0;
    lBusSetupFetchCommandStep = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  void resetProcessAdcSetupState() {
    isOtaCompleted = false;
    processNextOtaFrame = true;
    logRetreivalEnded = false;

    checkForCtrlCmdRsp = 0;
    checkForAccessKeyCmdRsp = 0;
    checkDipSetCmdRsp = 0;
    checkForExtCmdFetchRes = 0;
    checkForInputSetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    validEventLogNum = 0;
    read1000Logs = 0;
    receivedPollCount = 0;
    checkForRadioSetupFetchRes = 0;
    relaySetupFetchCommandStep = 0;
    checkForRelaySetupFetchRes = 0;
    checkForRadioSetupApplyRes = 0;
    checkForLBusSetupFetchRes = 0;
    lBusSetupFetchCommandStep = 0;
    checkForLBusSetupApplyRes = 0;
    checkForSounderSetupFetchRes = 0;
    checkForSounderSetupApplyRes = 0;
    checkForPanelDateTimeApplyRes = 0;
    checkForSystemConfigFetchRes = 0;
    checkForSystemConfigApplyRes = 0;
    checkForServiceDueFetchRes = 0;
    checkForAccessCodeSetupFetchRes = 0;
    accessCodeSetupFetchCommandStep = 0;
    checkForAccessCodeSetupApplyRes = 0;
    accessCodeSetupApplyCommandStep = 0;
    isLbusFetchHasErrors.value = false;
    lbusFetchErrors.value.clear();
    checkForPanelInfoSetupFetchRes = 0;
    checkForPanelInfoSetupApplyRes = 0;
    checkForGeneralModuleSetupFetchRes = 0;
    checkForGeneralModuleSetupApplyRes = 0;
    checkForLiveEventsRetrievalRes = 0;
    processDesc.value = "";
    checkForAdcSetupFetchRes = 0;

    bleManager.otaProcessState = OtaProcessState.sendNetworkPacket;
    isNetworkPacketProcess.value = true;

    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;

    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;

    cancelOperationDeadline();
  }

  String formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60);
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Future<void> bleProcess() async {
    switch (bleManager.bleStateMachineState) {
      case BleStates.PROCESS_PANEL_EVT_LOG_READ:
        bleCurrentState = BleStates.PROCESS_PANEL_EVT_LOG_READ;
        await handleTsEvtLogRead();
        break;

      case BleStates.PROCESS_WAIT_RSP:
        break;

      case BleStates.IDLE:
        break;

      default:
        break;
    }

    if (!bleManager.isConnected) {
      await bleManager.disconnectHandler(deviceId: connectedDeviceId.value);
    }
  }

  requestENCKey() async {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleManager.bleStateMachineState = BleStates.PROCESS_WAIT_RSP;
    await bleManager.sendAesKeyReq();
  }

  sendAuthPacket() async {
    await bleManager.sendAuthnMsg();
    bleManager.bleStateMachineState = BleStates.PROCESS_WAIT_RSP;
    bleCurrentState = BleStates.SEND_AUTHN_MSG;
  }

  sendExtOutApplyPacket() async {
    processDesc.value = StringConstants.sendingExtOutPacket;
    await bleManager.sendExtOutSetupApplyCmdPkt();
    bleManager.bleStateMachineState =
        BleStates.SEND_EXT_OUT_SETUP_CMD_FETCH_PACKET;
    bleCurrentState = BleStates.SEND_EXT_OUT_SETUP_CMD_FETCH_PACKET;
  }

  bool _shouldBumpOperationDeadline() {
    if (isOtaCompleted) return false;
    if (checkForCtrlCmdRsp == 2) return false;
    return true;
  }

  void cancelOperationDeadline() {
    _operationDeadlineTimer?.cancel();
    _operationDeadlineTimer = null;
  }

  void _restartOperationDeadlineTimer() {
    if (isOtaCompleted) return;
    _operationDeadlineTimer?.cancel();
    _operationDeadlineTimer = Timer(
      bleOperationDeadlineDuration,
      _onOperationDeadlineExceeded,
    );
  }

  void _onOperationDeadlineExceeded() {
    _operationDeadlineTimer = null;
    if (isOtaCompleted) return;
    if (checkForCtrlCmdRsp == 2) return;
    if (checkForAccessKeyCmdRsp == 1) {
      _onAccessKeyPollTimeout();
      return;
    }

    processDesc.value = StringConstants.operationTimedOut;
    unawaited(handleNetworkFlowNoResponse());
  }

  void startAccessKeyPollDeadline() {
    cancelAccessKeyPollDeadline();
    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;
    _accessKeyPollStartedAt = DateTime.now();
    _accessKeyPollDeadlineTimer = Timer(
      accessKeyPollTimeoutDuration,
      _onAccessKeyPollTimeout,
    );
  }

  void cancelAccessKeyPollDeadline() {
    _accessKeyPollDeadlineTimer?.cancel();
    _accessKeyPollDeadlineTimer = null;
    _accessKeyPollStartedAt = null;
  }

  void _onAccessKeyPollTimeout() {
    final duringAccessKeyPoll = checkForAccessKeyCmdRsp == 1;
    final sessionValidation = isSessionAccessCodeValidationOnly;
    if (!duringAccessKeyPoll && !sessionValidation) return;

    cancelAccessKeyPollDeadline();
    _rxTimeoutTimer?.cancel();
    _rxTimeoutTimer = null;
    _otherPacketsRxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer = null;
    cancelOperationDeadline();

    checkForAccessKeyCmdRsp = 0;
    bleManager.otaProcessState = OtaProcessState.notInUse;
    bleManager.resetPollInFlight();
    isSessionAccessCodeValidationOnly = false;
    processNextOtaFrame = false;

    processDesc.value = StringConstants.somethingWentWrong;
    isAccessKeyValid.value = false;
  }

  void cancelRxTimeout() {
    _rxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer?.cancel();
    cancelOperationDeadline();
  }

  LogModel? _parseEventLogFromPayload(List<int> payload, int eventLogNum) {
    try {
      if (payload.length < 130) {
        return null;
      }

      List<int> timestamp = payload.sublist(25, 29);
      int timestampDecimal =
          timestamp[3] |
          (timestamp[2] << 8) |
          (timestamp[1] << 16) |
          (timestamp[0] << 24);

      DateTime eventTime =
          timestampDecimal != 0x00
              ? TimestampConverter.clockTimeFromTimeStamp(timestampDecimal)
              : DateTime.now();

      String evtTextAscii = "";
      if (payload.length >= 124) {
        List<int> evtText = payload.sublist(55, 137);
        if (evtText.length > 1 && evtText[1] != 0x00) {
          int textLen = evtText[1];
          if (textLen > 0 && textLen < evtText.length - 2) {
            List<int> evtTextValue = evtText.sublist(2, 2 + textLen);
            evtTextAscii = String.fromCharCodes(evtTextValue);
          }
        }
      }

      String panelSource = "";
      if (payload.length >= 31) {
        if (payload[22] == EventConstants.evtTypeNetworkAddress) {
          panelSource =
              payload[42] == 0
                  ? "Module"
                  : payload[42] == 1
                  ? "Panel No. ${payload[43]}"
                  : payload[42] == 2
                  ? "Repeater No. ${payload[43]}"
                  : payload[42] == 3
                  ? "SOLAR"
                  : payload[42] == 4
                  ? "Server No. ${payload[43]}"
                  : payload[42] == 5
                  ? "Bluetooth"
                  : "";
        } else if (payload[22] == EventConstants.evtTypeAccess) {
          panelSource =
              payload[42] == 0
                  ? "Control"
                  : payload[42] == 1
                  ? "Keyboard"
                  : payload[42] == 2
                  ? "SOLAR"
                  : payload[42] == 3
                  ? "Server"
                  : payload[42] == 4
                  ? "Bluetooth"
                  : "";
        } else {
          panelSource = StringConstants.panelNo1;
        }
      }

      return LogModel(
        panelText: panelSource,
        eventId: eventLogNum.toString(),
        eventDateTime: eventTime,
        panelNo: payload.isNotEmpty ? payload[13].toString() : null,
        lBusNo: payload.length > 1 ? payload[14].toString() : null,
        moduleNo: payload.length > 2 ? payload[15].toString() : null,
        eventStatus:
            payload.length > 10
                ? EventConstants.getEventStatusValue(payload[23])
                : null,
        eventClass:
            payload.length > 7
                ? EventConstants.getEventClassValue(payload[20])
                : null,
        eventSource: panelSource,
        eventType:
            payload.length > 9
                ? EventConstants.getEventType(payload[22])
                : null,
        eventSubType:
            payload.length > 11
                ? EventConstants.getEventDescription(
                  payload[22],
                  payload[22] == EventConstants.evtTypeRestart
                      ? payload[42]
                      : payload[24],
                )
                : null,
        identifier:
            payload.length >= 32
                ? EventConstants.getEventIdentifier(
                  payload[22],
                  payload[42],
                  payload[43],
                  payload[44],
                  payload[29],
                  payload[31],
                  payload[33],
                )
                : null,
        text: evtTextAscii,
        isValid: timestampDecimal != 0x00,
        retrievedAt: DateTime.now(),
      );
    } catch (e) {
      return null;
    }
  }

  /// Pushes a firmware image with the shared bulk-transfer commands.
  ///
  /// Start uses differentiator [BleConstants.command.transferFirmwareUpgrade].
  /// Pages are cut from [image] after the start ack, using the same MTU budget
  /// as an event-log fetch, minus the 4-byte sequence and length. The end
  /// packet follows the last ack.
  Future<void> beginFirmwareUpgrade(
    Uint8List image, {
    void Function(int sent, int total)? onProgress,
  }) {
    if (!bleManager.isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }
    if (!bleManager.handshakeCompleteNotifier.value) {
      throw Exception(
        StringConstants.bleHandshakeNotCompleteCannotStartFirmwareUpgrade,
      );
    }
    if (image.isEmpty) {
      throw Exception(StringConstants.noPacketsPrepared);
    }
    if (_firmwareUpgradeCompleter != null) {
      _failFirmwareUpgrade(StringConstants.firmwareTransferFailed);
    }

    bleManager.bleCurrentState = BleStates.IDLE;
    bleManager.bleStateMachineState = BleStates.IDLE;
    _bulkTransferKind = BleConstants.command.transferFirmwareUpgrade;
    _newEventLogTimer?.cancel();
    _firmwareImageBytes = Uint8List.fromList(image);
    _firmwarePackets = const <FirmwarePacket>[];
    _firmwarePacketIndex = 0;
    _firmwareChunkWrittenAt = null;
    _firmwareChunkGapStartedAt = null;
    _firmwareProgress = onProgress;
    newEventLogPhase = NewEventLogPhase.waitStart;
    _newEventLogFetchOutstanding = false;
    final Completer<void> completer = Completer<void>();
    _firmwareUpgradeCompleter = completer;
    _armNewEventLogTimeout(timeout: firmwareUpgradeResponseTimeout);
    unawaited(_sendFirmwareUpgradeStart());
    return completer.future;
  }

  Future<void> _sendFirmwareUpgradeStart() async {
    try {
      await bleManager.newEventLogStartCmd(
        kind: BleConstants.command.transferFirmwareUpgrade,
      );
    } catch (error) {
      _failFirmwareUpgrade('$error');
    }
  }

  List<int> _firmwareImage(FirmwarePacket packet) {
    final bytes = packet.bytes;
    if (bytes.length < 2) return bytes;
    return Uint8List.sublistView(bytes, 2);
  }

  Future<void> _handleFirmwareUpgradeStart(BleRxFrame rx) async {
    final parsed = TsFrame.parse(rx.payload);
    if (!parsed.isValid) return;
    final String? reject = _ctrlStatusError(rx.payload);
    if (reject != null) {
      InputSetupPayloadDebug.logBleFrame(
        'RECEIVE',
        'firmware-upgrade-start $reject',
        rx.payload,
      );
      _failFirmwareUpgrade(reject);
      return;
    }
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      'firmware-upgrade-start',
      rx.payload,
    );
    _firmwareChunkGapStartedAt = DateTime.now();
    await bleManager.ensureSystemConfigMtu();
    if (newEventLogPhase != NewEventLogPhase.waitStart) return;
    final int pageBytes = BleManager.pushChunkBytesForMtu(
      bleManager.negotiatedAttMtu,
    );
    final Uint8List? image = _firmwareImageBytes;
    if (pageBytes <= 0 || image == null || image.isEmpty) {
      _failFirmwareUpgrade(StringConstants.deviceNotResponding);
      return;
    }
    final FirmwarePacketResult built = FirmwarePacketService().buildPackets(
      image,
      payloadSize: pageBytes,
    );
    if (built.packets.isEmpty) {
      _failFirmwareUpgrade(StringConstants.noPacketsPrepared);
      return;
    }
    _firmwarePackets = List<FirmwarePacket>.from(built.packets);
    _firmwarePacketIndex = 0;
    logger.Logger(
      'Firmware upgrade page=$pageBytes packets=${_firmwarePackets.length} '
      'mtu=${bleManager.negotiatedAttMtu}',
    );
    _firmwareProgress?.call(0, _firmwarePackets.length);
    await _sendNextFirmwareChunk();
  }

  Future<void> _sendNextFirmwareChunk() async {
    if (newEventLogPhase == NewEventLogPhase.idle) return;
    if (_firmwarePacketIndex < 0 ||
        _firmwarePacketIndex >= _firmwarePackets.length) {
      await _finishFirmwareUpgrade();
      return;
    }
    final FirmwarePacket packet = _firmwarePackets[_firmwarePacketIndex];
    final List<int> image = _firmwareImage(packet);
    _newEventLogFetchOutstanding = true;
    newEventLogPhase = NewEventLogPhase.waitFetch;
    processDesc.value =
        '${StringConstants.pleaseWaitWhileFirmwareUpgraded} '
        '${_firmwarePacketIndex + 1}/${_firmwarePackets.length}';
    _armNewEventLogTimeout(timeout: firmwareUpgradeResponseTimeout);
    final DateTime sendStarted = DateTime.now();
    final int? gapMs =
        _firmwareChunkGapStartedAt == null
            ? null
            : sendStarted
                .difference(_firmwareChunkGapStartedAt!)
                .inMilliseconds;
    await bleManager.newEventLogFetchCmd(
      sequence: packet.sequence,
      logCount: image.length,
      payload: image,
      label: 'firmware-upgrade',
      kind: BleConstants.command.transferFirmwareUpgrade,
    );
    final int sendMs = DateTime.now().difference(sendStarted).inMilliseconds;
    logger.Logger(
      'Firmware upgrade seq=${packet.sequence} '
      '${_firmwarePacketIndex + 1}/${_firmwarePackets.length} '
      'gap=${gapMs ?? '-'}ms send=${sendMs}ms',
    );
    _firmwareChunkWrittenAt = DateTime.now();
  }

  Future<void> _handleFirmwareUpgradeFetch(BleRxFrame rx) async {
    if (!_newEventLogFetchOutstanding) return;
    final parsed = TsFrame.parse(rx.payload);
    if (!parsed.isValid) return;
    _newEventLogFetchOutstanding = false;
    final int sequence =
        _firmwarePacketIndex >= 0 &&
                _firmwarePacketIndex < _firmwarePackets.length
            ? _firmwarePackets[_firmwarePacketIndex].sequence
            : 0;
    final DateTime ackAt = DateTime.now();
    final int? ackMs =
        _firmwareChunkWrittenAt == null
            ? null
            : ackAt.difference(_firmwareChunkWrittenAt!).inMilliseconds;
    _firmwareChunkWrittenAt = null;
    _firmwareChunkGapStartedAt = ackAt;
    logger.Logger(
      'Firmware upgrade seq=$sequence '
      '${_firmwarePacketIndex + 1}/${_firmwarePackets.length} '
      'ack=${ackMs ?? '-'}ms',
    );
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      'firmware-upgrade seq=$sequence '
          '${_firmwarePacketIndex + 1}/${_firmwarePackets.length}',
      rx.payload,
    );
    _firmwarePacketIndex += 1;
    _firmwareProgress?.call(_firmwarePacketIndex, _firmwarePackets.length);
    if (_firmwarePacketIndex < _firmwarePackets.length) {
      await _sendNextFirmwareChunk();
      return;
    }
    await _finishFirmwareUpgrade();
  }

  Future<void> _finishFirmwareUpgrade() async {
    final int sent = _firmwarePackets.length;
    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    _newEventLogFetchOutstanding = false;
    try {
      await bleManager.newEventLogEndCmd(
        sent,
        logLabel: 'firmware-upgrade-end',
        kind: BleConstants.command.transferFirmwareUpgrade,
      );
    } catch (error) {
      _failFirmwareUpgrade('$error');
      return;
    }
    newEventLogPhase = NewEventLogPhase.idle;
    _firmwareImageBytes = null;
    _firmwareChunkWrittenAt = null;
    _firmwareChunkGapStartedAt = null;
    final Completer<void>? pending = _firmwareUpgradeCompleter;
    _firmwareUpgradeCompleter = null;
    _firmwareProgress = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
  }

  /// Sends command `0x0F` in instruction control mode with payload `[1]`,
  /// then waits for the panel's reply on that command.
  Future<void> confirmFirmwareUpgradeComplete() {
    if (_firmwareCompleteCompleter != null) {
      _finishFirmwareComplete(error: StringConstants.firmwareTransferFailed);
    }
    final Completer<void> completer = Completer<void>();
    _firmwareCompleteCompleter = completer;
    _firmwareCompleteTimer?.cancel();
    _firmwareCompleteTimer = Timer(const Duration(seconds: 15), () {
      _finishFirmwareComplete(error: StringConstants.deviceNotResponding);
    });
    unawaited(_sendFirmwareUpgradeComplete(completer));
    return completer.future;
  }

  Future<void> _sendFirmwareUpgradeComplete(Completer<void> completer) async {
    try {
      final Uint8List pkt = bleManager.buildFirmwareUpgradeCompletePacket();
      InputSetupPayloadDebug.logBleFrame(
        'TRANSMIT',
        'firmware-upgrade-complete',
        pkt,
      );
      await bleManager.sendSmallDataFrame(0x1000, pkt.length, pkt);
    } catch (error) {
      if (identical(_firmwareCompleteCompleter, completer)) {
        _finishFirmwareComplete(error: '$error');
      }
    }
  }

  bool _takeFirmwareCompleteResponse(BleRxFrame rx) {
    final Completer<void>? pending = _firmwareCompleteCompleter;
    if (pending == null || !_isFirmwareCompleteResponse(rx.payload)) {
      return false;
    }
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      'firmware-upgrade-complete',
      rx.payload,
    );
    if (rx.payload.length > 4) {
      bleManager.u8RxPktCnt = rx.payload[4];
    }
    _finishFirmwareComplete(error: _firmwareCompleteStatusError(rx.payload));
    return true;
  }

  bool _isFirmwareCompleteResponse(List<int> payload) {
    final int mode = BleConstants.mode.instruction.ctrl;
    final int command = BleConstants.command.firmwareUpgradeComplete;
    if (payload.length > TsFrame.commandOffset &&
        payload[TsFrame.modeOffset] == mode &&
        payload[TsFrame.commandOffset] == command) {
      return true;
    }
    return payload.length > 12 && payload[10] == mode && payload[12] == command;
  }

  String? _firmwareCompleteStatusError(List<int> payload) {
    final TsFrameView parsed = TsFrame.parse(payload);
    final int? status;
    if (parsed.isValid && parsed.data.isNotEmpty) {
      status = parsed.data[0];
    } else if (payload.length > 13 &&
        payload[10] == BleConstants.mode.instruction.ctrl) {
      status = payload[13];
    } else {
      return parsed.isValid ? null : StringConstants.ctrlInvalidPacket;
    }
    return _ctrlStatusMessage(status);
  }

  /// Sends an engineering test and completes with the control status.
  /// Ack is `0x02`. Invalid key is returned only when [acceptInvalidKey] is
  /// set; otherwise it is an error, like the other control failures.
  /// The observation is not sent back.
  Future<int> startEngineeringTest(
    int testCategory, {
    int target = 0,
    Duration timeout = const Duration(minutes: 5),
    bool acceptInvalidKey = false,
  }) {
    if (!bleManager.isConnected) {
      return Future<int>.error(Exception(StringConstants.deviceNotConnected));
    }
    if (_ledTestCompleter != null) {
      _finishLedTest(error: StringConstants.deviceNotResponding);
    }
    final Completer<int> completer = Completer<int>();
    _engineeringTestCategory = testCategory & BleConstants.base;
    _engineeringTestTarget = target & BleConstants.base;
    _acceptInvalidKey = acceptInvalidKey;
    _ledTestCompleter = completer;
    _ledTestTimer = Timer(timeout, () {
      _finishLedTest(error: StringConstants.deviceNotResponding);
    });
    unawaited(_sendEngineeringTest(completer, testCategory, target));
    return completer.future;
  }

  /// Sends a major engineering command. Payload bytes 1 and 2 stay 0.
  /// The next control reply is logged with this command's name.
  Future<void> sendEngineeringMajor(int major) {
    if (!bleManager.isConnected) {
      return Future<void>.error(Exception(StringConstants.deviceNotConnected));
    }
    _armEngineeringMajor(major, waitForReply: false);
    return bleManager.sendEngineeringMajorPkt(major);
  }

  /// Sends a major engineering command and completes with the control status.
  /// Ack is `0x02`. Any other control failure, send error, or timeout fails.
  Future<int> sendEngineeringMajorAndWait(
    int major, {
    Duration timeout = const Duration(seconds: 15),
  }) {
    if (!bleManager.isConnected) {
      return Future<int>.error(Exception(StringConstants.deviceNotConnected));
    }
    final Completer<int> completer = Completer<int>();
    _armEngineeringMajor(
      major,
      waitForReply: true,
      completer: completer,
      timeout: timeout,
    );
    unawaited(_sendEngineeringMajor(completer, major));
    return completer.future;
  }

  void _armEngineeringMajor(
    int major, {
    required bool waitForReply,
    Completer<int>? completer,
    Duration timeout = const Duration(minutes: 5),
  }) {
    _finishEngineeringMajor(error: StringConstants.deviceNotResponding);
    _engineeringMajorPending = major & BleConstants.base;
    _engineeringMajorCompleter = waitForReply ? completer : null;
    _engineeringMajorTimer?.cancel();
    _engineeringMajorTimer = Timer(timeout, () {
      _finishEngineeringMajor(error: StringConstants.deviceNotResponding);
    });
  }

  Future<void> _sendEngineeringMajor(Completer<int> completer, int major) async {
    try {
      await bleManager.sendEngineeringMajorPkt(major);
    } catch (error) {
      if (identical(_engineeringMajorCompleter, completer)) {
        _finishEngineeringMajor(error: '$error');
      }
    }
  }

  bool _takeEngineeringMajorResponse(BleRxFrame rx) {
    final int? major = _engineeringMajorPending;
    if (major == null || !_isLedTestCtrlReply(rx.payload)) return false;
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      BleConstants.engineeringMajor.logName(major),
      rx.payload,
    );
    if (rx.payload.length > 4) {
      bleManager.u8RxPktCnt = rx.payload[4];
    }
    _finishEngineeringMajor(error: _ctrlStatusError(rx.payload));
    return true;
  }

  /// Drops a Default All reply wait. A later reply is ignored.
  void cancelEngineeringMajorWait() {
    _finishEngineeringMajor(error: StringConstants.deviceNotResponding);
  }

  void _finishEngineeringMajor({String? error}) {
    _engineeringMajorTimer?.cancel();
    _engineeringMajorTimer = null;
    _engineeringMajorPending = null;
    final Completer<int>? pending = _engineeringMajorCompleter;
    _engineeringMajorCompleter = null;
    if (pending == null || pending.isCompleted) return;
    if (error == null) {
      pending.complete(BleConstants.ctrlStatus.ack);
    } else {
      pending.completeError(Exception(error));
    }
  }

  /// Drops an engineering-test wait. A later reply is ignored.
  void cancelEngineeringTest() {
    _ledTestTimer?.cancel();
    _ledTestTimer = null;
    _acceptInvalidKey = false;
    final Completer<int>? pending = _ledTestCompleter;
    _ledTestCompleter = null;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(Exception(StringConstants.deviceNotResponding));
    }
  }

  Future<void> _sendEngineeringTest(
    Completer<int> completer,
    int testCategory,
    int target,
  ) async {
    try {
      await bleManager.sendEngineeringTestPkt(testCategory, target: target);
    } catch (error) {
      if (identical(_ledTestCompleter, completer)) {
        _finishLedTest(error: '$error');
      }
    }
  }

  bool _takeLedTestResponse(BleRxFrame rx) {
    if (_ledTestCompleter == null || !_isLedTestCtrlReply(rx.payload)) {
      return false;
    }
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      BleConstants.engineeringTest.logName(
        _engineeringTestCategory,
        target: _engineeringTestTarget,
      ),
      rx.payload,
    );
    if (rx.payload.length > 4) {
      bleManager.u8RxPktCnt = rx.payload[4];
    }
    final String? error = _ctrlStatusError(rx.payload);
    if (_acceptInvalidKey && error == StringConstants.ctrlInvalidKey) {
      _finishLedTest(status: BleConstants.ctrlStatus.invalidKey);
      return true;
    }
    _finishLedTest(error: error);
    return true;
  }

  /// The panel answers engineering mode with a control message, not an echo
  /// of command `0x10` and the test payload. Ack finishes the wait. A control
  /// failure status is reported on the ready card.
  bool _isLedTestCtrlReply(List<int> payload) {
    final int mode = BleConstants.mode.instruction.ctrl;
    final bool instructionCtrl =
        (payload.length > TsFrame.modeOffset &&
            payload[TsFrame.modeOffset] == mode) ||
        (payload.length > 10 && payload[10] == mode);
    if (!instructionCtrl) return false;
    final parsed = TsFrame.parse(payload);
    if (parsed.isValid && parsed.data.isNotEmpty) {
      return _isCtrlStatusValue(parsed.data[0]);
    }
    if (payload.length > TsFrame.commandOffset &&
        _isCtrlStatusValue(payload[TsFrame.commandOffset])) {
      return true;
    }
    return payload.length > 12 && _isCtrlStatusValue(payload[12]);
  }

  bool _isCtrlStatusValue(int status) {
    return status == BleConstants.ctrlStatus.ack ||
        status == BleConstants.ctrlStatus.invalidKey ||
        status == BleConstants.ctrlStatus.invalidCmd ||
        status == BleConstants.ctrlStatus.invalidPacket ||
        status == BleConstants.ctrlStatus.accessDenied ||
        status == BleConstants.ctrlStatus.bleWorking ||
        status == BleConstants.ctrlStatus.usbWorking;
  }

  void _finishLedTest({String? error, int? status}) {
    _ledTestTimer?.cancel();
    _ledTestTimer = null;
    _acceptInvalidKey = false;
    final Completer<int>? pending = _ledTestCompleter;
    _ledTestCompleter = null;
    if (pending == null || pending.isCompleted) return;
    if (error == null) {
      pending.complete(status ?? BleConstants.ctrlStatus.ack);
    } else {
      pending.completeError(Exception(error));
    }
  }

  void _finishFirmwareComplete({String? error}) {
    _firmwareCompleteTimer?.cancel();
    _firmwareCompleteTimer = null;
    final Completer<void>? pending = _firmwareCompleteCompleter;
    _firmwareCompleteCompleter = null;
    if (pending == null || pending.isCompleted) return;
    if (error == null) {
      pending.complete();
    } else {
      pending.completeError(error);
    }
  }

  void _failFirmwareUpgrade(String message) {
    if (_bulkTransferKind != BleConstants.command.transferFirmwareUpgrade &&
        _firmwareUpgradeCompleter == null) {
      return;
    }
    newEventLogPhase = NewEventLogPhase.idle;
    _newEventLogFetchOutstanding = false;
    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    _cancelNewEventLogPacketTimeout();
    _firmwareImageBytes = null;
    _firmwareChunkWrittenAt = null;
    _firmwareChunkGapStartedAt = null;
    final Completer<void>? pending = _firmwareUpgradeCompleter;
    _firmwareUpgradeCompleter = null;
    _firmwareProgress = null;
    processDesc.value = message;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(Exception(message));
    }
  }

  Future<void> beginSystemConfigDownload({bool previewOnly = false}) async {
    _bulkTransferKind = BleConstants.command.transferSystemConfigDownload;
    _newEventLogTimer?.cancel();
    _cancelNewEventLogPacketTimeout();
    _newEventLogPacketRetries = 0;
    prepareSystemConfigTransfer(previewOnly: previewOnly);
    isSystemConfigFetchCommandActive.value = true;
    isSystemConfigFetchDone.value = false;
    processDesc.value = StringConstants.downloadingSystemConfig;
    newEventLogPhase = NewEventLogPhase.waitStart;
    _newEventLogFetchOutstanding = false;
    systemConfigSequence = 1;
    _armNewEventLogTimeout();
    await bleManager.newEventLogStartCmd(kind: _bulkTransferKind);
  }

  Future<void> beginSystemConfigUpload() async {
    _bulkTransferKind = BleConstants.command.transferSystemConfigUpload;
    _newEventLogTimer?.cancel();
    prepareSystemConfigTransfer();
    isSystemConfigApplyCommandActive.value = true;
    isSystemConfigApplyDone.value = false;
    processDesc.value = StringConstants.applyingSystemConfig;
    newEventLogPhase = NewEventLogPhase.waitStart;
    _newEventLogFetchOutstanding = false;
    systemConfigSequence = 1;
    _armNewEventLogTimeout();
    await bleManager.newEventLogStartCmd(kind: _bulkTransferKind);
  }

  Future<void> _handleSystemConfigDownloadStart(BleRxFrame rx) async {
    final parsed = TsFrame.parse(rx.payload);
    if (!parsed.isValid) return;
    final String? reject = _ctrlStatusError(rx.payload);
    if (reject != null) {
      InputSetupPayloadDebug.logBleFrame(
        'RECEIVE',
        'system-config-download-start $reject',
        rx.payload,
      );
      _failSystemConfigTransfer(reject);
      return;
    }
    if (parsed.data.length < 2) return;

    // Four-byte replies are the old info layout: chunk count, then byte size.
    // The fetch length is that byte size. A two-byte reply is the size alone.
    final int chunkCount = parsed.data[0] | (parsed.data[1] << 8);
    final bool hasByteSize = parsed.data.length >= 4;
    final int total =
        hasByteSize ? parsed.data[2] | (parsed.data[3] << 8) : chunkCount;
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      hasByteSize
          ? 'system-config-download-start size=$total chunkCount=$chunkCount'
          : 'system-config-download-start size=$total',
      rx.payload,
    );
    if (total <= 0) {
      _failSystemConfigTransfer(StringConstants.systemConfigSizeMismatch);
      return;
    }
    await bleManager.ensureSystemConfigMtu();
    systemConfigChunkBytes = bleManager.systemConfigPullChunkBytes();
    if (systemConfigChunkBytes <= 0) {
      _failSystemConfigTransfer(StringConstants.deviceNotResponding);
      return;
    }
    systemConfigTotalSize = total;
    systemConfigFilled = 0;
    systemConfigSequence = 1;
    systemConfigAssembly = Uint8List(total);
    systemConfigChunkCount = SystemConfigPayload.pullStepCount(
      total,
      chunkBytes: systemConfigChunkBytes,
    );
    print(
      'SYSTEM_CONFIG download size=$total chunk=$systemConfigChunkBytes '
      'steps=$systemConfigChunkCount mtu=${bleManager.negotiatedAttMtu}',
    );
    await _sendNextSystemConfigDownload();
  }

  Future<void> _sendNextSystemConfigDownload() async {
    if (newEventLogPhase == NewEventLogPhase.idle) return;
    final int size = SystemConfigPayload.pullChunkSizeFor(
      systemConfigTotalSize,
      systemConfigSequence - 1,
      chunkBytes: systemConfigChunkBytes,
    );
    if (size <= 0) {
      _failSystemConfigTransfer(StringConstants.systemConfigSizeMismatch);
      return;
    }
    systemConfigExpectedChunkSize = size;
    _newEventLogFetchOutstanding = true;
    _newEventLogPacketRetries = 0;
    newEventLogPhase = NewEventLogPhase.waitFetch;
    processDesc.value =
        '${StringConstants.downloadingSystemConfig} '
        '$systemConfigSequence/$systemConfigChunkCount';
    _armNewEventLogTimeout();
    _armNewEventLogPacketTimeout();
    await bleManager.newEventLogFetchCmd(
      sequence: systemConfigSequence,
      logCount: size,
      label: 'system-config-download',
      kind: BleConstants.command.transferSystemConfigDownload,
    );
  }

  Future<void> _handleSystemConfigDownloadFetch(BleRxFrame rx) async {
    if (!_newEventLogFetchOutstanding) return;
    final parsed = TsFrame.parse(rx.payload);
    if (!parsed.isValid) return;
    _newEventLogFetchOutstanding = false;
    _cancelNewEventLogPacketTimeout();
    _newEventLogPacketRetries = 0;
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      'system-config-download seq=$systemConfigSequence '
          'asked=$systemConfigExpectedChunkSize got=${parsed.data.length}',
      rx.payload,
    );
    final int size = systemConfigExpectedChunkSize;
    if (parsed.data.length != size ||
        systemConfigFilled + size > systemConfigAssembly.length) {
      _failSystemConfigTransfer(StringConstants.systemConfigSizeMismatch);
      return;
    }
    systemConfigAssembly.setRange(
      systemConfigFilled,
      systemConfigFilled + size,
      parsed.data,
    );
    systemConfigFilled += size;
    systemConfigSequence += 1;
    if (systemConfigFilled < systemConfigTotalSize) {
      await _sendNextSystemConfigDownload();
      return;
    }
    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    newEventLogPhase = NewEventLogPhase.idle;
    await bleManager.newEventLogEndCmd(
      systemConfigFilled,
      kind: BleConstants.command.transferSystemConfigDownload,
    );
    _completeSystemConfigFetch();
  }

  Future<void> _handleSystemConfigUploadStart(BleRxFrame rx) async {
    final parsed = TsFrame.parse(rx.payload);
    if (!parsed.isValid) return;
    final String? reject = _ctrlStatusError(rx.payload);
    if (reject != null) {
      InputSetupPayloadDebug.logBleFrame(
        'RECEIVE',
        'system-config-upload-start $reject',
        rx.payload,
      );
      _failSystemConfigTransfer(reject);
      return;
    }
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      'system-config-upload-start',
      rx.payload,
    );
    await bleManager.ensureSystemConfigMtu();
    final int chunkBytes = bleManager.systemConfigPushChunkBytes();
    if (chunkBytes <= 0) {
      _failSystemConfigTransfer(StringConstants.deviceNotResponding);
      return;
    }
    final Uint8List configBytes =
        SystemConfigPayload.fromBleProcess(this).toBytes();
    systemConfigChunkBytes = chunkBytes;
    systemConfigPushChunks = SystemConfigPayload.pushChunks(
      configBytes,
      chunkBytes: chunkBytes,
    );
    systemConfigChunkCount = systemConfigPushChunks.length;
    systemConfigTotalSize = configBytes.length;
    systemConfigSequence = 1;
    if (systemConfigChunkCount == 0) {
      _failSystemConfigTransfer(StringConstants.deviceNotResponding);
      return;
    }
    print(
      'SYSTEM_CONFIG upload size=$systemConfigTotalSize chunk=$chunkBytes '
      'steps=$systemConfigChunkCount mtu=${bleManager.negotiatedAttMtu}',
    );
    await _sendNextSystemConfigUpload();
  }

  Future<void> _sendNextSystemConfigUpload() async {
    if (newEventLogPhase == NewEventLogPhase.idle) return;
    final int index = systemConfigSequence - 1;
    if (index < 0 || index >= systemConfigPushChunks.length) {
      _failSystemConfigTransfer(StringConstants.systemConfigSizeMismatch);
      return;
    }
    final Uint8List chunk = systemConfigPushChunks[index];
    _newEventLogFetchOutstanding = true;
    newEventLogPhase = NewEventLogPhase.waitFetch;
    processDesc.value =
        '${StringConstants.applyingSystemConfig} '
        '$systemConfigSequence/$systemConfigChunkCount';
    _armNewEventLogTimeout();
    await bleManager.newEventLogFetchCmd(
      sequence: systemConfigSequence,
      logCount: chunk.length,
      payload: chunk,
      label: 'system-config-upload',
      kind: BleConstants.command.transferSystemConfigUpload,
    );
  }

  Future<void> _handleSystemConfigUploadFetch(BleRxFrame rx) async {
    if (!_newEventLogFetchOutstanding) return;
    final parsed = TsFrame.parse(rx.payload);
    if (!parsed.isValid) return;
    _newEventLogFetchOutstanding = false;
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      'system-config-upload seq=$systemConfigSequence',
      rx.payload,
    );
    systemConfigSequence += 1;
    if (systemConfigSequence - 1 < systemConfigChunkCount) {
      await _sendNextSystemConfigUpload();
      return;
    }
    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    newEventLogPhase = NewEventLogPhase.idle;
    await bleManager.newEventLogEndCmd(
      systemConfigTotalSize,
      kind: BleConstants.command.transferSystemConfigUpload,
    );
    _completeSystemConfigApply();
  }

  /// Drops the rows on screen. The live session keeps running.
  void clearLiveEventLogs() {
    validEventLogs.value = <LogModel>[];
    validEventLogNum = 0;
    validEventLogCount.value = 0;
    isValidLogRecieved.value = false;
  }

  /// Streams [logs] into the live-event table and does not send a panel command.
  /// [keepLogs] continues from the sample index where the last pause stopped.
  Future<bool> beginDemoLiveEvents(
    List<LogModel> logs, {
    bool keepLogs = false,
  }) async {
    _liveEventStartTimer?.cancel();
    _liveEventStartTimer = null;
    _liveEventDemoTimer?.cancel();
    _liveEventDemoTimer = null;
    _liveEventDemo = true;
    final int generation = ++_liveEventGeneration;
    liveEventPhase = LiveEventPhase.listening;
    liveEventRunning.value = true;
    if (!keepLogs) {
      _liveEventDemoIndex = 0;
      validEventLogNum = 0;
      validEventLogCount.value = 0;
      validEventLogs.value = <LogModel>[];
      isValidLogRecieved.value = false;
    }
    processDesc.value = '';
    const int chunkSize = 10;
    _liveEventDemoTimer = Timer.periodic(const Duration(milliseconds: 80), (
      timer,
    ) {
      if (generation != _liveEventGeneration ||
          liveEventPhase != LiveEventPhase.listening) {
        timer.cancel();
        return;
      }
      if (_liveEventDemoIndex >= logs.length) {
        timer.cancel();
        _liveEventDemoTimer = null;
        return;
      }
      final int end =
          _liveEventDemoIndex + chunkSize < logs.length
              ? _liveEventDemoIndex + chunkSize
              : logs.length;
      final List<LogModel> next = List<LogModel>.from(validEventLogs.value)
        ..addAll(logs.sublist(_liveEventDemoIndex, end));
      validEventLogs.value = next;
      validEventLogNum = next.length;
      validEventLogCount.value = next.length;
      isValidLogRecieved.value = true;
      _liveEventDemoIndex = end;
    });
    return true;
  }

  /// Fills [newEventLogProgress] with [logs] and does not send a panel command.
  Future<void> playDemoEventLogs(List<LogModel> logs) async {
    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    _cancelNewEventLogPacketTimeout();
    newEventLogPhase = NewEventLogPhase.idle;
    _newEventLogFetchOutstanding = false;
    _bulkTransferKind = BleConstants.command.transferEventLog;
    newEventLogsReceived.clear();
    _newEventLogRawRecords.clear();
    validEventLogs.value = [];
    newEventLogCount = logs.length;
    _newEventLogRemaining = logs.length;
    _newEventLogNoticeId = 0;
    _newEventLogNotice = null;
    _newEventLogStartedAt = DateTime.now();
    _publishNewEventLogProgress(done: false);
    const int chunkSize = 40;
    for (var start = 0; start < logs.length; start += chunkSize) {
      await Future.delayed(const Duration(milliseconds: 40));
      if (newEventLogCount != logs.length) return;
      final int end =
          start + chunkSize < logs.length ? start + chunkSize : logs.length;
      newEventLogsReceived.addAll(logs.sublist(start, end));
      validEventLogs.value = List<LogModel>.from(newEventLogsReceived);
      _newEventLogRemaining = logs.length - newEventLogsReceived.length;
      _publishNewEventLogProgress(done: false);
    }
    final DateTime? started = _newEventLogStartedAt;
    final double seconds =
        started == null
            ? 0
            : DateTime.now().difference(started).inMilliseconds / 1000;
    _newEventLogNoticeId += 1;
    _newEventLogNotice = 'Log retrieval took ${seconds.toStringAsFixed(1)} s';
    _publishNewEventLogProgress(done: true);
    _deliverSavedEventLogs();
  }

  Future<bool> beginNewEventLogRetrieval() async {
    if (!bleManager.isConnected) return false;

    _bulkTransferKind = BleConstants.command.transferEventLog;
    _newEventLogTimer?.cancel();
    _cancelNewEventLogPacketTimeout();
    newEventLogPhase = NewEventLogPhase.waitStart;
    newEventLogCount = 0;
    _newEventLogSequence = 1;
    _newEventLogRemaining = 0;
    _newEventLogPacketCapacity = 0;
    _newEventLogFetchCount = 0;
    _newEventLogEmptyReplies = 0;
    _newEventLogPacketRetries = 0;
    _newEventLogFetchOutstanding = false;
    _newEventLogFetchSentAt = null;
    _newEventLogNoticeId = 0;
    _newEventLogNotice = null;
    newEventLogsReceived.clear();
    _newEventLogRawRecords.clear();
    _newEventLogFinishing = false;
    validEventLogs.value = [];
    _newEventLogStartedAt = DateTime.now();
    _publishNewEventLogProgress(done: false);
    _armNewEventLogTimeout();
    await bleManager.newEventLogStartCmd(
      kind: BleConstants.command.transferEventLog,
    );
    return true;
  }

  void _armNewEventLogTimeout({Duration timeout = const Duration(minutes: 2)}) {
    _newEventLogTimer?.cancel();
    if (_bulkTransferKind != BleConstants.command.transferEventLog &&
        _bulkTransferKind !=
            BleConstants.command.transferSystemConfigDownload) {
      _cancelNewEventLogPacketTimeout();
    }
    _newEventLogTimer = Timer(timeout, () {
      if (_bulkTransferKind ==
              BleConstants.command.transferSystemConfigDownload ||
          _bulkTransferKind ==
              BleConstants.command.transferSystemConfigUpload) {
        _failSystemConfigTransfer(StringConstants.deviceNotResponding);
        return;
      }
      if (_bulkTransferKind == BleConstants.command.transferFirmwareUpgrade) {
        _failFirmwareUpgrade(StringConstants.deviceNotResponding);
        return;
      }
      _finishNewEventLogFetch();
    });
  }

  void _cancelNewEventLogPacketTimeout() {
    _newEventLogPacketTimer?.cancel();
    _newEventLogPacketTimer = null;
  }

  void _armNewEventLogPacketTimeout() {
    _cancelNewEventLogPacketTimeout();
    if (_bulkTransferKind == BleConstants.command.transferEventLog) {
      _newEventLogPacketTimer = Timer(_eventLogFetchPacketTimeout, () {
        unawaited(_retryNewEventLogFetchPacket());
      });
      return;
    }
    if (_bulkTransferKind ==
        BleConstants.command.transferSystemConfigDownload) {
      _newEventLogPacketTimer = Timer(_eventLogFetchPacketTimeout, () {
        unawaited(_retrySystemConfigDownloadPacket());
      });
    }
  }

  Future<void> _retrySystemConfigDownloadPacket() async {
    if (!_newEventLogFetchOutstanding) return;
    if (newEventLogPhase != NewEventLogPhase.waitFetch) return;
    if (_bulkTransferKind !=
        BleConstants.command.transferSystemConfigDownload) {
      return;
    }
    if (_newEventLogPacketRetries >= _maxEventLogFetchPacketRetries) {
      debugPrint(
        'TX/RX: TIMEOUT: system-config-download '
        'seq=$systemConfigSequence asked=$systemConfigExpectedChunkSize '
        'retries=$_newEventLogPacketRetries',
      );
      _failSystemConfigTransfer(StringConstants.deviceNotResponding);
      return;
    }

    _newEventLogPacketRetries += 1;
    debugPrint(
      'TX/RX: RETRY: system-config-download '
      'seq=$systemConfigSequence asked=$systemConfigExpectedChunkSize '
      'retry=$_newEventLogPacketRetries',
    );
    _armNewEventLogTimeout();
    _armNewEventLogPacketTimeout();
    try {
      await bleManager.newEventLogFetchCmd(
        sequence: systemConfigSequence,
        logCount: systemConfigExpectedChunkSize,
        label: 'system-config-download retry=$_newEventLogPacketRetries',
        kind: BleConstants.command.transferSystemConfigDownload,
      );
    } catch (error) {
      _failSystemConfigTransfer(error.toString());
    }
  }

  Future<void> _retryNewEventLogFetchPacket() async {
    if (!_newEventLogFetchOutstanding) return;
    if (newEventLogPhase != NewEventLogPhase.waitFetch) return;
    if (_bulkTransferKind != BleConstants.command.transferEventLog) return;
    if (_newEventLogPacketRetries >= _maxEventLogFetchPacketRetries) {
      print(
        'TX/RX: TIMEOUT: event-log-fetch seq=$_newEventLogSequence '
        'asked=$_newEventLogFetchCount retries=$_newEventLogPacketRetries',
      );
      await _stopNewEventLogFetchAfterPacketTimeout();
      return;
    }
    _newEventLogPacketRetries += 1;
    print(
      'TX/RX: RETRY: event-log-fetch seq=$_newEventLogSequence '
      'asked=$_newEventLogFetchCount retry=$_newEventLogPacketRetries',
    );
    await _repeatNewEventLogFetch();
  }

  int _maxNewEventLogsPerResponse() {
    // return 3;
    final int attMtu = bleManager.negotiatedAttMtu;
    final int recordSize = EventLogRecordParser.recordSize;
    if (attMtu <= BLE_ATT_HEADER_SIZE || recordSize <= 0) return 0;

    final int writeBudget = attMtu - BLE_ATT_HEADER_SIZE;
    if (writeBudget <= BLE_FRAME_FILED_SIZE) return 0;

    final int tsBudget = writeBudget - BLE_FRAME_FILED_SIZE;
    if (tsBudget <= TsFrame.overhead) return 0;

    final int commandDataBudget = tsBudget - TsFrame.overhead;
    if (commandDataBudget < recordSize) return 0;
    return commandDataBudget ~/ recordSize;
  }

  Future<void> _handleNewEventLogFrame(BleRxFrame rx) async {
    switch (newEventLogPhase) {
      case NewEventLogPhase.waitStart:
        await _handleNewEventLogStart(rx);
      case NewEventLogPhase.waitFetch:
        await _handleNewEventLogFetch(rx);
      case NewEventLogPhase.idle:
        return;
    }
  }

  Future<void> _handleNewEventLogStart(BleRxFrame rx) async {
    if (_bulkTransferKind == BleConstants.command.transferFirmwareUpgrade) {
      await _handleFirmwareUpgradeStart(rx);
      return;
    }
    if (_bulkTransferKind ==
        BleConstants.command.transferSystemConfigDownload) {
      await _handleSystemConfigDownloadStart(rx);
      return;
    }
    if (_bulkTransferKind == BleConstants.command.transferSystemConfigUpload) {
      await _handleSystemConfigUploadStart(rx);
      return;
    }
    final parsed = TsFrame.parse(rx.payload);
    if (!parsed.isValid) return;
    final String? reject = _ctrlStatusError(rx.payload);
    if (reject != null) {
      InputSetupPayloadDebug.logBleFrame(
        'RECEIVE',
        'event-log-start $reject',
        rx.payload,
      );
      _abortNewEventLogFetch(message: reject);
      return;
    }
    if (parsed.data.length < 2) return;

    newEventLogCount = parsed.data[0] | (parsed.data[1] << 8);
    if (bleManager.negotiatedAttMtu <= BLE_ATT_HEADER_SIZE) {
      final String deviceId =
          bleManager.selectedDevice?.id ?? bleManager.connectedDeviceId.value;
      if (deviceId.isNotEmpty) {
        bleManager.negotiatedAttMtu = await bleManager.flutterReactiveBle
            .requestMtu(deviceId: deviceId, mtu: 256);
      }
      if (newEventLogPhase != NewEventLogPhase.waitStart) return;
    }
    _newEventLogPacketCapacity = _maxNewEventLogsPerResponse();
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      'event-log-start count=$newEventLogCount '
          'mtu=${bleManager.negotiatedAttMtu} '
          'record=${EventLogRecordParser.recordSize} '
          'perPacket=$_newEventLogPacketCapacity',
      rx.payload,
    );

    if (newEventLogCount <= 0) {
      await _finishNewEventLogFetch();
      return;
    }
    if (_newEventLogPacketCapacity <= 0) return;

    _newEventLogRemaining = newEventLogCount;
    _newEventLogSequence = 1;
    await _sendNextNewEventLogFetch();
  }

  Future<void> _sendNextNewEventLogFetch() async {
    if (newEventLogPhase == NewEventLogPhase.idle) return;
    if (_newEventLogRemaining <= 0 || _newEventLogPacketCapacity <= 0) {
      await _finishNewEventLogFetch();
      return;
    }

    _newEventLogFetchCount =
        _newEventLogRemaining < _newEventLogPacketCapacity
            ? _newEventLogRemaining
            : _newEventLogPacketCapacity;
    _newEventLogEmptyReplies = 0;
    _newEventLogPacketRetries = 0;
    await _repeatNewEventLogFetch();
  }

  Future<void> _repeatNewEventLogFetch() async {
    if (newEventLogPhase == NewEventLogPhase.idle) return;
    _newEventLogFetchOutstanding = true;
    newEventLogPhase = NewEventLogPhase.waitFetch;
    _armNewEventLogTimeout();
    _armNewEventLogPacketTimeout();
    _newEventLogFetchSentAt = DateTime.now();
    final String label =
        _newEventLogPacketRetries == 0
            ? 'event-log-fetch'
            : 'event-log-fetch retry=$_newEventLogPacketRetries';
    await bleManager.newEventLogFetchCmd(
      sequence: _newEventLogSequence,
      logCount: _newEventLogFetchCount,
      label: label,
      kind: BleConstants.command.transferEventLog,
    );
  }

  Future<void> _handleNewEventLogFetch(BleRxFrame rx) async {
    if (_bulkTransferKind == BleConstants.command.transferFirmwareUpgrade) {
      await _handleFirmwareUpgradeFetch(rx);
      return;
    }
    if (_bulkTransferKind ==
        BleConstants.command.transferSystemConfigDownload) {
      await _handleSystemConfigDownloadFetch(rx);
      return;
    }
    if (_bulkTransferKind == BleConstants.command.transferSystemConfigUpload) {
      await _handleSystemConfigUploadFetch(rx);
      return;
    }
    if (!_newEventLogFetchOutstanding) return;

    final parsed = TsFrame.parse(rx.payload);
    if (!parsed.isValid) return;

    _newEventLogFetchOutstanding = false;
    _cancelNewEventLogPacketTimeout();
    _newEventLogPacketRetries = 0;
    final int? elapsedMs =
        _newEventLogFetchSentAt == null
            ? null
            : DateTime.now()
                .difference(_newEventLogFetchSentAt!)
                .inMilliseconds;
    _newEventLogFetchSentAt = null;
    final bool recordsFit =
        parsed.data.isNotEmpty &&
        parsed.data.length % EventLogRecordParser.recordSize == 0;
    if (!recordsFit) {
      _newEventLogEmptyReplies += 1;
      InputSetupPayloadDebug.logBleFrame(
        'RECEIVE',
        'event-log-fetch seq=$_newEventLogSequence '
            'asked=$_newEventLogFetchCount parsed=0 '
            'emptyReply=$_newEventLogEmptyReplies'
            '${elapsedMs == null ? '' : ' elapsed=${elapsedMs}ms'}',
        rx.payload,
      );
      if (_newEventLogEmptyReplies <= 3) {
        await _repeatNewEventLogFetch();
        return;
      }
      _abortNewEventLogFetch();
      return;
    }
    _newEventLogEmptyReplies = 0;
    final List<Uint8List> records = EventLogRecordParser.recordSlices(
      parsed.data,
    );
    _newEventLogRawRecords.addAll(records);
    InputSetupPayloadDebug.logBleFrame(
      'RECEIVE',
      'event-log-fetch seq=$_newEventLogSequence '
          'asked=$_newEventLogFetchCount parsed=${records.length} '
          'received=${_newEventLogRawRecords.length}'
          '${elapsedMs == null ? '' : ' elapsed=${elapsedMs}ms'}',
      rx.payload,
    );

    _newEventLogRemaining -= _newEventLogFetchCount;
    _newEventLogSequence += 1;
    _publishNewEventLogProgress(done: false);
    if (_newEventLogRemaining <= 0) {
      await bleManager.newEventLogEndCmd(
        _newEventLogRawRecords.length,
        kind: BleConstants.command.transferEventLog,
      );
      await _finishNewEventLogFetch();
      return;
    }
    await _sendNextNewEventLogFetch();
  }

  Future<void> _finishNewEventLogFetch() async {
    if (_newEventLogFinishing) return;
    if (newEventLogPhase == NewEventLogPhase.idle &&
        onNewEventLogsReady == null) {
      return;
    }
    _newEventLogFinishing = true;
    newEventLogPhase = NewEventLogPhase.idle;
    _newEventLogFetchOutstanding = false;
    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    _cancelNewEventLogPacketTimeout();
    _newEventLogPacketRetries = 0;
    final DateTime? started = _newEventLogStartedAt;
    _newEventLogStartedAt = null;
    if (started != null) {
      final double seconds =
          DateTime.now().difference(started).inMilliseconds / 1000;
      _newEventLogNoticeId += 1;
      _newEventLogNotice = 'Log retrieval took ${seconds.toStringAsFixed(1)} s';
    }
    try {
      await _applyEventLogCrc();
      _deliverSavedEventLogs();
      _publishNewEventLogProgress(done: true);
    } finally {
      onNewEventLogsReady = null;
      _newEventLogFinishing = false;
    }
  }

  Future<void> _applyEventLogCrc() async {
    if (_newEventLogRawRecords.isEmpty) return;
    final DateTime shownAt = DateTime.now();
    _publishNewEventLogProgress(done: false, parsing: true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final List<LogModel> logs = EventLogRecordParser.parseRecords(
      _newEventLogRawRecords,
    );
    _newEventLogRawRecords.clear();
    newEventLogsReceived
      ..clear()
      ..addAll(logs);
    const int minimumVisibleMs = 400;
    final int elapsed = DateTime.now().difference(shownAt).inMilliseconds;
    if (elapsed < minimumVisibleMs) {
      await Future<void>.delayed(
        Duration(milliseconds: minimumVisibleMs - elapsed),
      );
    }
  }

  Future<void> _stopNewEventLogFetchAfterPacketTimeout() async {
    newEventLogPhase = NewEventLogPhase.idle;
    _newEventLogFetchOutstanding = false;
    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    _cancelNewEventLogPacketTimeout();
    try {
      await bleManager.newEventLogEndCmd(
        _newEventLogRawRecords.length,
        kind: BleConstants.command.transferEventLog,
      );
    } catch (error) {
      print('TX/RX: event-log-end after fetch timeout failed: $error');
    }
    _abortNewEventLogFetch();
  }

  void _abortNewEventLogFetch({String? message}) {
    newEventLogPhase = NewEventLogPhase.idle;
    _newEventLogFetchOutstanding = false;
    _newEventLogTimer?.cancel();
    _newEventLogTimer = null;
    _cancelNewEventLogPacketTimeout();
    _newEventLogPacketRetries = 0;
    _newEventLogStartedAt = null;
    onNewEventLogsReady = null;
    _newEventLogRawRecords.clear();
    _newEventLogFinishing = false;
    final String? notice = message?.trim();
    if (notice != null && notice.isNotEmpty) {
      processDesc.value = notice;
      _newEventLogNoticeId += 1;
      _newEventLogNotice = notice;
    }
    final int percent = newEventLogProgress.value.percent;
    newEventLogProgress.value = NewEventLogProgress(
      percent: percent,
      logs: List<LogModel>.from(newEventLogsReceived),
      done: false,
      failed: true,
      noticeId: _newEventLogNoticeId,
      notice: _newEventLogNotice,
    );
  }

  void _deliverSavedEventLogs() {
    final void Function(List<LogModel> logs)? ready = onNewEventLogsReady;
    onNewEventLogsReady = null;
    ready?.call(List<LogModel>.from(newEventLogsReceived));
  }

  void _publishNewEventLogProgress({required bool done, bool parsing = false}) {
    final int total = newEventLogCount;
    final int received =
        total <= 0 ? 0 : (total - _newEventLogRemaining).clamp(0, total);
    final int percent =
        done || parsing
            ? 100
            : total <= 0
            ? 0
            : ((received * 100) / total).floor().clamp(0, 99);
    newEventLogProgress.value = NewEventLogProgress(
      percent: percent,
      logs: List<LogModel>.from(newEventLogsReceived),
      done: done,
      parsing: parsing && !done,
      noticeId: _newEventLogNoticeId,
      notice: _newEventLogNotice,
    );
  }

  void dispose() {
    _failFirmwareUpgrade(StringConstants.firmwareTransferFailed);
    _liveEventStartTimer?.cancel();
    _liveEventDemoTimer?.cancel();
    _newEventLogTimer?.cancel();
    _cancelNewEventLogPacketTimeout();
    _rxTimeoutTimer?.cancel();
    cancelOperationDeadline();
    cancelAccessKeyPollDeadline();
    validEventLogCount.dispose();
    validEventLogs.dispose();
    liveEventRunning.dispose();
    newEventLogProgress.dispose();
    read1000LogsCount.dispose();
    isValidLogRecieved.dispose();
    receivedSystemConfigCrc.dispose();
  }

  Future<void> _continueAfterNetworkPacket() async {
    if (isInputSetupFetchCommandActive.value) {
      bleManager.otaProcessState = OtaProcessState.sendInputSetupFetchCmdPkt;
      checkForInputSetupFetchRes = 1;
      isInputSetupFetchDone.value = false;
      processDesc.value = StringConstants.downloadInputSetup;
      startRxTimeout();
      await bleManager.sendInputSetupFetchCmdPkt();
      return;
    }

    if (isInputSetupApplyActive.value) {
      bleManager.otaProcessState = OtaProcessState.sendInputSetupApplyCmdPkt;
      checkForInputSetupApplyRes = 1;
      isInputSetupApplyDone.value = false;
      processDesc.value = StringConstants.applyingInputSetup;
      startRxTimeout();
      await bleManager.sendInputSetupApplyCmdPkt();
      return;
    }

    bleManager.otaProcessState = OtaProcessState.sendPollPacket;
    startRxTimeout();
    await bleManager.sendPollPacket();
  }

  void _clearLeftoverSetupOperationFlags() {
    _clearInputSetupOperationFlags();
    _clearExtOutOperationFlags();
    _clearRelaySetupOperationFlags();
    _clearZoneSetupOperationFlags();
    _clearPanelPropertiesOperationFlags();
    isRadioSetupFetchCommandActive.value = false;
    isRadioSetupCommandApplyActive.value = false;
    isModuleSetupFetchCommandActive.value = false;
    isLBusSetupFetchCommandActive.value = false;
    isLBusSetupApplyCommandActive.value = false;
    lBusSetupFetchCommandStep = 0;
    lBusSetupDataFetchCommandStep = 0;
    lBusSetupApplyCommandStep = 0;
    isSounderSetupFetchCommandActive.value = false;
    isSounderSetupApplyCommandActive.value = false;
    sounderSetupFetchRelayCommandStep = 0;
    sounderSetupFetchZoneCommandStep = 1;
    sounderSetupFetchExtOutCommandStep = 1;
    sounderSetupApplyRelayCommandStep = 0;
    sounderSetupApplyGeneralCommandStep = 0;
    sounderSetupApplyZoneCommandStep = 0;
    sounderSetupApplyExtOutCommandStep = 0;
    isSystemConfigFetchCommandActive.value = false;
    isSystemConfigApplyCommandActive.value = false;
    isAccessCodeSetupFetchCommandActive.value = false;
    isAccessCodeSetupApplyCommandActive.value = false;
    isPanelDateTimeApplyCommandActive.value = false;
    panelInfoSetupApplyCommandStep = 0;
    generalModuleSetupApplyCommandStep = 0;
    isAdcSetupFetchCommandActive.value = false;
    isEventLogRetrievalFetchCommandActive.value = false;
  }

  void _clearInputSetupOperationFlags() {
    isInputSetupFetchCommandActive.value = false;
    isInputSetupApplyActive.value = false;
    checkForInputSetupFetchRes = 0;
    checkForInputSetupApplyRes = 0;
  }

  void _clearExtOutOperationFlags() {
    isExtOutCommandFetchActive.value = false;
    isExtOutCommandApplyActive.value = false;
    checkForExtCmdFetchRes = 0;
    checkForExtCmdApplyRes = 0;
    checkDipSetCmdRsp = 0;
  }

  void _clearZoneSetupOperationFlags() {
    isZoneSetupFetchCommandActive.value = false;
    isZoneSetupCommandApplyActive.value = false;
    checkForZoneSetupFetchRes = 0;
    checkForZoneSetupApplyRes = 0;
    zoneSetupFetchCommandStep = 0;
    zoneSetupApplyCommandStep = 0;
  }

  bool get _panelPropertiesOperationActive =>
      isPanelInfoSetupFetchCommandActive.value ||
      isPanelInfoSetupApplyCommandActive.value ||
      isGeneralModuleSetupFetchCommandActive.value ||
      isGeneralModuleSetupApplyCommandActive.value ||
      isServiceDueFetchCommandActive.value ||
      isServiceDueApplyCommandActive.value;

  void _clearPanelPropertiesOperationFlags() {
    isPanelInfoSetupFetchCommandActive.value = false;
    isPanelInfoSetupApplyCommandActive.value = false;
    isGeneralModuleSetupFetchCommandActive.value = false;
    isGeneralModuleSetupApplyCommandActive.value = false;
    isServiceDueFetchCommandActive.value = false;
    isServiceDueApplyCommandActive.value = false;
    checkForPanelPropertiesFetchRes = 0;
    checkForPanelPropertiesApplyRes = 0;
  }

  void _finishPanelPropertiesFetch() {
    bleManager.otaProcessState = OtaProcessState.notInUse;
    cancelOperationDeadline();
    checkForPanelPropertiesFetchRes = 0;
    isPanelPropertiesFetchDone.value = true;
    isAccessKeyValid.value = true;
    _rememberLiveSystemConfigCrc(SystemConfigImageSection.panel);
    isPanelInfoSetupFetchCommandActive.value = false;
    isGeneralModuleSetupFetchCommandActive.value = false;
    isServiceDueFetchCommandActive.value = false;
  }

  void _finishPanelPropertiesApply() {
    bleManager.otaProcessState = OtaProcessState.notInUse;
    cancelOperationDeadline();
    checkForPanelPropertiesApplyRes = 0;
    isPanelPropertiesApplyDone.value = true;
    isAccessKeyValid.value = true;
    _rememberLiveSystemConfigCrc(SystemConfigImageSection.panel);
    if (isPanelInfoSetupApplyCommandActive.value) {
      isPanelInfoSetupApplyCommandActive.value = false;
      isPanelInfoSetupApplyDone.value = true;
    }
    if (isGeneralModuleSetupApplyCommandActive.value) {
      isGeneralModuleSetupApplyCommandActive.value = false;
      isGeneralModuleSetupApplyDone.value = true;
    }
    if (isServiceDueApplyCommandActive.value) {
      isServiceDueApplyCommandActive.value = false;
      isServiceDueApplyDone.value = true;
    }
  }

  void _clearRelaySetupOperationFlags() {
    isRelaySetupFetchCommandActive.value = false;
    isRelaySetupCommandApplyActive.value = false;
    checkForRelaySetupFetchRes = 0;
    checkForRelaySetupApplyRes = 0;
    relaySetupFetchCommandStep = 0;
    relaySetupApplyCommandStep = 0;
  }

  void startRxTimeout({bool bumpOperationDeadline = true}) {
    maxOtherPacketsRetriesReached.value = false;
    if (isOtaCompleted) return;

    if (_shouldBumpOperationDeadline()) {
      if (bumpOperationDeadline) {
        _restartOperationDeadlineTimer();
      }
    } else {
      cancelOperationDeadline();
    }

    _rxTimeoutTimer?.cancel();

    _rxTimeoutTimer = Timer(const Duration(seconds: 15), () async {
      if (isOtaCompleted) return;

      rxTimeoutRetryCount++;

      processDesc.value =
          "${StringConstants.noResponseFromDevice} ($rxTimeoutRetryCount/$maxRxRetries)";

      if (rxTimeoutRetryCount >= maxRxRetries) {
        processDesc.value = StringConstants.deviceNotResponding;
        unawaited(handleNetworkFlowNoResponse());
        return;
      }

      bleManager.resetPollInFlight();
      processNextOtaFrame = true;

      await handleTsEvtLogRead();
    });
  }

  void restartInitialNetworkFlow() {
    startOtherPacketsRxTimeout(timeout: const Duration(seconds: 12));
    Get.find<BleLogController>().restartNetworkFlow();
  }

  Future<void> handleNetworkFlowNoResponse() async {
    if (_networkFlowFailureHandling || isOtaCompleted) return;

    if (checkForAccessKeyCmdRsp == 1 || isSessionAccessCodeValidationOnly) {
      _onAccessKeyPollTimeout();
      return;
    }

    if (isInputSetupFetchCommandActive.value || isInputSetupApplyActive.value) {
      _clearInputSetupOperationFlags();
    }

    if (isExtOutCommandFetchActive.value || isExtOutCommandApplyActive.value) {
      _clearExtOutOperationFlags();
      cancelRxTimeout();
      cancelOperationDeadline();
      bleManager.otaProcessState = OtaProcessState.notInUse;
      processDesc.value = StringConstants.deviceNotResponding;
      maxOtherPacketsRetriesReached.value = true;
      return;
    }

    if (isZoneSetupFetchCommandActive.value ||
        isZoneSetupCommandApplyActive.value) {
      _clearZoneSetupOperationFlags();
      cancelRxTimeout();
      cancelOperationDeadline();
      bleManager.otaProcessState = OtaProcessState.notInUse;
      processDesc.value = StringConstants.deviceNotResponding;
      maxOtherPacketsRetriesReached.value = true;
      return;
    }

    if (isRelaySetupFetchCommandActive.value ||
        isRelaySetupCommandApplyActive.value) {
      _clearRelaySetupOperationFlags();
      cancelRxTimeout();
      cancelOperationDeadline();
      bleManager.otaProcessState = OtaProcessState.notInUse;
      processDesc.value = StringConstants.deviceNotResponding;
      maxOtherPacketsRetriesReached.value = true;
      return;
    }

    if (isSounderSetupFetchCommandActive.value ||
        isSounderSetupApplyCommandActive.value) {
      isSounderSetupFetchCommandActive.value = false;
      isSounderSetupApplyCommandActive.value = false;
      checkForSounderSetupFetchRes = 0;
      checkForSounderSetupApplyRes = 0;
      sounderSetupFetchRelayCommandStep = 0;
      sounderSetupApplyRelayCommandStep = 0;
      cancelRxTimeout();
      cancelOperationDeadline();
      bleManager.otaProcessState = OtaProcessState.notInUse;
      processDesc.value = StringConstants.deviceNotResponding;
      maxOtherPacketsRetriesReached.value = true;
      return;
    }

    if (isPanelDateTimeApplyCommandActive.value) {
      isPanelDateTimeApplyCommandActive.value = false;
      checkForPanelDateTimeApplyRes = 0;
      cancelRxTimeout();
      cancelOperationDeadline();
      bleManager.otaProcessState = OtaProcessState.notInUse;
      processDesc.value = StringConstants.deviceNotResponding;
      maxOtherPacketsRetriesReached.value = true;
      return;
    }

    if (isSystemConfigFetchCommandActive.value ||
        isSystemConfigApplyCommandActive.value) {
      _failSystemConfigTransfer(StringConstants.deviceNotResponding);
      return;
    }

    if (isAdcSetupFetchCommandActive.value) {
      isAdcSetupFetchCommandActive.value = false;
      checkForAdcSetupFetchRes = 0;
      cancelRxTimeout();
      cancelOperationDeadline();
      bleManager.otaProcessState = OtaProcessState.notInUse;
      processDesc.value = StringConstants.deviceNotResponding;
      maxOtherPacketsRetriesReached.value = true;
      return;
    }

    if (isAccessCodeSetupFetchCommandActive.value ||
        isAccessCodeSetupApplyCommandActive.value) {
      isAccessCodeSetupFetchCommandActive.value = false;
      isAccessCodeSetupApplyCommandActive.value = false;
      checkForAccessCodeSetupFetchRes = 0;
      checkForAccessCodeSetupApplyRes = 0;
      accessCodeSetupFetchCommandStep = 0;
      accessCodeSetupApplyCommandStep = 0;
      cancelRxTimeout();
      cancelOperationDeadline();
      bleManager.otaProcessState = OtaProcessState.notInUse;
      processDesc.value = StringConstants.deviceNotResponding;
      maxOtherPacketsRetriesReached.value = true;
      return;
    }

    if (_panelPropertiesOperationActive) {
      _clearPanelPropertiesOperationFlags();
      cancelRxTimeout();
      cancelOperationDeadline();
      bleManager.otaProcessState = OtaProcessState.notInUse;
      processDesc.value = StringConstants.deviceNotResponding;
      maxOtherPacketsRetriesReached.value = true;
      return;
    }

    networkFlowRestartCount++;
    processDesc.value =
        '${StringConstants.noResponseFromDevice} ($networkFlowRestartCount/$maxNetworkFlowRestarts)';

    if (networkFlowRestartCount < maxNetworkFlowRestarts) {
      restartInitialNetworkFlow();
      return;
    }

    _networkFlowFailureHandling = true;
    maxOtherPacketsRetriesReached.value = true;
    cancelRxTimeout();
    isOtaCompleted = true;
    processNextOtaFrame = false;
    bleManager.otaProcessState = OtaProcessState.notInUse;
    await Get.find<BleLogController>().onNetworkFlowFailed();
    _networkFlowFailureHandling = false;
  }

  void startOtherPacketsRxTimeout({Duration? timeout}) {
    if (checkForAccessKeyCmdRsp == 1) {
      return;
    }

    _rxTimeoutTimer?.cancel();
    _otherPacketsRxTimeoutTimer?.cancel();
    cancelOperationDeadline();

    _otherPacketsRxTimeoutTimer = Timer(
      timeout ?? const Duration(seconds: 12),
      () {
        unawaited(handleNetworkFlowNoResponse());
      },
    );
  }

  Future<void> handleTsEvtLogRead() async {
    if (isOtaCompleted ||
        bleManager.otaProcessState == OtaProcessState.notInUse) {
      return;
    }

    if (processNextOtaFrame) {
      startRxTimeout();
      processNextOtaFrame = false;

      switch (bleManager.otaProcessState) {
        case OtaProcessState.sendNetworkPacket:
          processDesc.value = StringConstants.sendingNetworkPacket;
          await bleManager.sendNetworkPacket();
          break;
        case OtaProcessState.sendPollPacket:
          await bleManager.sendPollPacket();
          break;
        case OtaProcessState.sendAccessKeyPacket:
          await bleManager.sendAccessKeyPkt();
          break;
        case OtaProcessState.sendControlCmdPacket:
          await bleManager.sendStartCntrlCmdPkt();
          break;
        case OtaProcessState.sendStopCntrlCmdPkt:
          await bleManager.sendStopCntrlCmdPkt();
          break;
        case OtaProcessState.sendContinuousPollPacket:
          await bleManager.sendPollPacket();
          break;
        case OtaProcessState.notInUse:
          break;
        case OtaProcessState.otaWaitRsp:
          break;
        case OtaProcessState.sendExtOutSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendDipSettingFetchCmd:
          break;
        case OtaProcessState.sendExtOutSetupApplyCmdPkt:
          break;
        case OtaProcessState.sendInputSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendInputSetupApplyCmdPkt:
          break;
        case OtaProcessState.sendRelaySetupFetchCmdPkt:
          break;
        case OtaProcessState.sendRelaySetupApplyCmdPkt:
          break;
        case OtaProcessState.sendZoneSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendZoneSetupApplyCmdPkt:
          break;
        case OtaProcessState.sendRadioSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendRadioSetupApplyCmdPkt:
          break;
        case OtaProcessState.sendModuleSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendLBusSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendLBusSetupApplyCmdPkt:
          break;
        case OtaProcessState.sendSounderSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendSounderSetupApplyCmdPkt:
          break;
        case OtaProcessState.sendPanelDateTimeApplyCmdPkt:
          break;
        case OtaProcessState.sendSystemConfigFetchCmdPkt:
          break;
        case OtaProcessState.sendSystemConfigApplyCmdPkt:
          break;
        case OtaProcessState.sendServiceDueFetchCmdPkt:
          break;
        case OtaProcessState.sendServiceDueApplyCmdPkt:
          break;
        case OtaProcessState.sendAccessCodeSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendAccessCodeSetupApplyCmdPkt:
          break;
        case OtaProcessState.sendPanelInfoSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendPanelInfoSetupApplyCmdPkt:
          break;
        case OtaProcessState.sendGeneralModuleSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendGeneralModuleSetupApplyCmdPkt:
          break;
        case OtaProcessState.sendPanelPropertiesSetupFetchCmdPkt:
          break;
        case OtaProcessState.sendPanelPropertiesSetupApplyCmdPkt:
          break;
        case OtaProcessState.sendLiveEventsRetrievalFetchCmdPkt:
          break;
        case OtaProcessState.sendAdcSetupFetchCmdPkt:
          await bleManager.sendDiagnosticsSetupFetchCmdPkt();
          break;
      }
      startRxTimeout();
    } else {
      await Future.delayed(const Duration(milliseconds: 10));
    }
  }

  Future<void> runStateMachine() async {
    if (_isStateMachineRunning) return;

    _isStateMachineRunning = true;

    while (!isOtaCompleted && !_restartRequested) {
      try {
        await bleProcess();
        await Future.delayed(const Duration(milliseconds: 5));
      } catch (e) {
        break;
      }
    }

    _isStateMachineRunning = false;
    _restartRequested = false;
  }
}
