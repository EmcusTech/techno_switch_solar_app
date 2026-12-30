import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fbp;
import 'package:Technoswitch/ble/blue_plus_adapter.dart';
import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:Technoswitch/ble/controller/ble_log_controller.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/logger.dart';
import 'ble_frame.dart';
import 'ts_frame.dart';
import 'aes_key.dart' as aes;
import 'ble_crypto.dart';
import 'ble_encryption_config.dart';
import 'ble_process.dart';
import 'package:Technoswitch/models/access_code_mode_model.dart';
import 'package:Technoswitch/models/l_bus_setup_data_model.dart';
import 'package:Technoswitch/config/ble/ext_out_setup_payload.dart';
import 'package:Technoswitch/config/ble/ext_out_setup_payload_debug.dart';
import 'package:Technoswitch/config/ble/input_setup_payload.dart';
import 'package:Technoswitch/config/ble/input_setup_payload_debug.dart';
import 'package:Technoswitch/config/ble/panel_access_lvl_setup_payload.dart';
import 'package:Technoswitch/config/ble/panel_date_time_payload.dart';
import 'package:Technoswitch/config/ble/panel_access_lvl_setup_payload_debug.dart';
import 'package:Technoswitch/config/ble/panel_properties_setup_payload.dart';
import 'package:Technoswitch/config/ble/panel_properties_setup_payload_debug.dart';
import 'package:Technoswitch/config/ble/relay_setup_payload.dart';
import 'package:Technoswitch/config/ble/relay_setup_payload_debug.dart';
import 'package:Technoswitch/config/ble/sounder_setup_payload.dart';
import 'package:Technoswitch/config/ble/sounder_setup_payload_debug.dart';
import 'package:Technoswitch/config/ble/system_config_payload.dart';
import 'package:Technoswitch/config/ble/system_config_payload_debug.dart';
import 'package:Technoswitch/config/ble/zone_setup_payload.dart';
import 'package:Technoswitch/config/ble/zone_setup_payload_debug.dart';
import 'package:Technoswitch/utils/modes/relay_mode_util.dart';
import 'package:Technoswitch/utils/modes/general_quipment_mode_util.dart';
import 'package:Technoswitch/utils/modes/zone_equipment_mode_util.dart';
import 'package:Technoswitch/utils/modes/ext_out_equipment_mode_util.dart';
import 'package:Technoswitch/utils/modes/l_bus_payload_config.dart';
import 'package:Technoswitch/utils/constants/ble/ble_msd_utils.dart';
import 'package:Technoswitch/usb/usb_cdc_link.dart';
import 'package:Technoswitch/usb/usb_com_port.dart';

const int BLE_FAILED = 0;
const int BLE_SUCCESS = 1;

const int enBLE_SOF_MSB = 0xAA;
const int enBLE_SOF_LSB = 0x55;
const int enBLE_EOF_MSB = 0xEE;
const int enBLE_EOF_LSB = 0xBB;

const int enBLE_SOF_MSB_POS = 0;
const int enBLE_SOF_LSB_POS = 1;
const int enBLE_CMD_MSB_POS = 2;
const int enBLE_CMD_LSB_POS = 3;
const int enBLE_TOF_POS = 4;
const int enBLE_DATA_LEN_MSB_POS = 5;
const int enBLE_DATA_LEN_LSB_POS = 6;
const int enBLE_DATA_POS = 7;

const int BLE_FRAME_FILED_SIZE = 11;

/// ATT opcode plus attribute handle. One write or notification value is the
/// negotiated ATT MTU minus this header.
const int BLE_ATT_HEADER_SIZE = 3;

enum BleStates {
  REQ_ENCY_KEY,
  SEND_AUTHN_MSG,
  PROCESS_PANEL_EVT_LOG_READ,
  PROCESS_PANEL_LIVE_EVENTS_READ,
  PROCESS_WAIT_RSP,
  IDLE,
  SEND_START_FIRMWARE_PACKET,
  SEND_END_FIRMWARE_PACKET,
  SEND_FIRMWARE_PACKET,
  SEND_JUMP_FIRMWARE_PACKET,
  SEND_EXT_OUT_SETUP_CMD_FETCH_PACKET,
  SEND_EXT_OUT_SETUP_CMD_APPLY_PACKET,
  SEND_INPUT_SETUP_CMD_FETCH_PACKET,
  SEND_INPUT_SETUP_CMD_APPLY_PACKET,
  SEND_RELAY_SETUP_CMD_FETCH_PACKET,
  SEND_RELAY_SETUP_CMD_APPLY_PACKET,
  SEND_ZONE_SETUP_CMD_FETCH_PACKET,
  SEND_ZONE_SETUP_CMD_APPLY_PACKET,
  SEND_RADIO_SETUP_CMD_FETCH_PACKET,
  SEND_RADIO_SETUP_CMD_APPLY_PACKET,
  SEND_MODULE_SETUP_CMD_FETCH_PACKET,
  SEND_L_BUS_SETUP_CMD_FETCH_PACKET,
  SEND_L_BUS_SETUP_CMD_APPLY_PACKET,
  SEND_SOUNDER_SETUP_CMD_FETCH_PACKET,
  SEND_SOUNDER_SETUP_CMD_APPLY_PACKET,
  SEND_PANEL_DATE_TIME_CMD_APPLY_PACKET,
  SEND_SYSTEM_CONFIG_FETCH_PACKET,
  SEND_SYSTEM_CONFIG_APPLY_PACKET,
  SEND_SERVICE_DUE_SETUP_CMD_FETCH_PACKET,
  SEND_SERVICE_DUE_SETUP_CMD_APPLY_PACKET,
  SEND_ACCESS_CODE_SETUP_CMD_FETCH_PACKET,
  SEND_ACCESS_CODE_SETUP_CMD_APPLY_PACKET,
  SEND_PANEL_INFO_SETUP_CMD_FETCH_PACKET,
  SEND_PANEL_INFO_SETUP_CMD_APPLY_PACKET,
  SEND_GENERAL_MODULE_SETUP_CMD_FETCH_PACKET,
  SEND_GENERAL_MODULE_SETUP_CMD_APPLY_PACKET,
  SEND_ADC_SETUP_CMD_FETCH_PACKET,
}

enum DeviceConnectState { notConnected, registerNotifyHandler, running }

enum OtaProcessState {
  sendNetworkPacket,
  sendPollPacket,
  sendAccessKeyPacket,
  sendControlCmdPacket,
  sendStopCntrlCmdPkt,
  sendContinuousPollPacket,
  otaWaitRsp,
  notInUse,
  sendExtOutSetupFetchCmdPkt,
  sendExtOutSetupApplyCmdPkt,
  sendDipSettingFetchCmd,
  sendInputSetupFetchCmdPkt,
  sendInputSetupApplyCmdPkt,
  sendRelaySetupFetchCmdPkt,
  sendRelaySetupApplyCmdPkt,
  sendZoneSetupFetchCmdPkt,
  sendZoneSetupApplyCmdPkt,
  sendRadioSetupFetchCmdPkt,
  sendRadioSetupApplyCmdPkt,
  sendModuleSetupFetchCmdPkt,
  sendLBusSetupFetchCmdPkt,
  sendLBusSetupApplyCmdPkt,
  sendSounderSetupFetchCmdPkt,
  sendSounderSetupApplyCmdPkt,
  sendPanelDateTimeApplyCmdPkt,
  sendSystemConfigFetchCmdPkt,
  sendSystemConfigApplyCmdPkt,
  sendServiceDueFetchCmdPkt,
  sendServiceDueApplyCmdPkt,
  sendAccessCodeSetupFetchCmdPkt,
  sendAccessCodeSetupApplyCmdPkt,
  sendPanelInfoSetupFetchCmdPkt,
  sendPanelInfoSetupApplyCmdPkt,
  sendGeneralModuleSetupFetchCmdPkt,
  sendGeneralModuleSetupApplyCmdPkt,
  sendPanelPropertiesSetupFetchCmdPkt,
  sendPanelPropertiesSetupApplyCmdPkt,
  sendLiveEventsRetrievalFetchCmdPkt,
  sendAdcSetupFetchCmdPkt,
}

enum BleOperationMode {
  none,
  firmwareUpgrade,
  logRetrieval,
  liveEventsRetrieval,
  extOutFetch,
  extOutApply,
  inputSetupFetch,
  inputSetupApply,
  relaySetupFetch,
  relaySetupApply,
  zoneSetupFetch,
  zoneSetupApply,
  radioSetupFetch,
  radioSetupApply,
  moduleSetupFetch,
  lBusSetupFetch,
  lBusSetupApply,
  sounderSetupFetch,
  sounderSetupApply,
  panelDateTimeApply,
  systemConfigFetch,
  systemConfigApply,
  serviceDueFetch,
  serviceDueApply,
  accessCodeSetupFetch,
  accessCodeSetupApply,
  panelInfoSetupFetch,
  panelInfoSetupApply,
  generalModuleSetupFetch,
  generalModuleSetupApply,
  adcSetupFetch,
}

const String BLE_AUTHN_MSG = StringConstants.bleAuthMsg;

class BleManager extends GetxService {
  /// USB firmware drops the first access-code frame after the port opens.
  /// Turn this off once that reply arrives on the first write.
  static const bool usbAccessKeyNeedsSecondWrite = true;

  int u8TxPktCnt = 0;
  int u8RxPktCnt = 0;

  /// ATT MTU reported for the current connection.
  int negotiatedAttMtu = 0;

  BleStates bleCurrentState = BleStates.REQ_ENCY_KEY;
  BleStates bleStateMachineState = BleStates.REQ_ENCY_KEY;
  BleOperationMode currentOperationMode = BleOperationMode.none;

  Map<String, dynamic> bleAESKey = {};
  BleRxFrame bleRxFrame = BleRxFrame();
  int txData = 0;

  final FlutterReactiveBle flutterReactiveBle = FlutterReactiveBle();
  final Uuid serviceUuid = Uuid.parse(StringConstants.bleServiceUuid);
  final Uuid notifyUuid = Uuid.parse(StringConstants.bleNotifyUuid);
  final Uuid writeUuid = Uuid.parse(StringConstants.bleWriteUuid);

  DiscoveredDevice? selectedDevice;
  QualifiedCharacteristic? notifyChar;
  QualifiedCharacteristic? writeChar;
  StreamSubscription<DiscoveredDevice>? _scanSub;
  bool _pollInFlight = false;
  int receivedPollCount = 0;
  StreamSubscription<ConnectionStateUpdate>? _connectionSub;
  bool _connectedOnce = false;
  bool _connectInProgress = false;
  bool get isConnectInProgress => _connectInProgress;
  DateTime? _lastDisconnectAt;
  bool _isGattConnected = false;
  StreamSubscription<List<int>>? _notifySub;
  final UsbCdcLink usbLink = UsbCdcLink();
  StreamSubscription<Uint8List>? _usbFrameSub;
  bool _usbClosing = false;
  bool isBleDisconnected = true;

  bool get isUsbLink => usbLink.isOpen;
  bool isLogRetrievalDoneOnce = false;
  late BleProcess bleProcess;

  BleManager() {
    flutterReactiveBle.logLevel = LogLevel.verbose;
    bleProcess = BleProcess(this);
  }

  ValueNotifier<String> get processDesc => bleProcess.processDesc;

  ValueNotifier<bool> get maxBleConnectionRetriesReached =>
      bleProcess.maxBleConnectionRetriesReached;

  ValueNotifier<bool> get maxOtherPacketsRetriesReached =>
      bleProcess.maxOtherPacketsRetriesReached;

  ValueNotifier<String> get connectedDeviceId => bleProcess.connectedDeviceId;

  ValueNotifier<String> get panelName => bleProcess.panelName;

  final ValueNotifier<bool> _isConnectedNotifier = ValueNotifier<bool>(false);

  ValueNotifier<bool> get isConnectedNotifier => _isConnectedNotifier;

  final ValueNotifier<bool> handshakeCompleteNotifier = ValueNotifier<bool>(
    false,
  );

  final ValueNotifier<String> bleFirmwareVersion = ValueNotifier<String>('');

  final ValueNotifier<String> bleHardwareVersion = ValueNotifier<String>('');

  Completer<void>? _handshakeCompleter;

  bool get isConnected => _isConnectedNotifier.value;

  final ValueNotifier<fbp.BluetoothDevice?> connectedBtDevice =
      ValueNotifier<fbp.BluetoothDevice?>(null);

  ValueNotifier<String> get accessKey => bleProcess.accessKey;

  ValueNotifier<int> get accessKeyLength => bleProcess.accessKeyLength;

  ValueNotifier<bool?> get isAccessKeyValid => bleProcess.isAccessKeyValid;

  ValueNotifier<int> get bleManufacturerData => bleProcess.bleManufacturerData;

  ValueNotifier<String> get extZoneMode => bleProcess.extZoneMode;

  ValueNotifier<int> get extZoneActuatorType => bleProcess.extZoneActuatorType;

  ValueNotifier<int> get extZoneFunction => bleProcess.extZoneFunction;

  ValueNotifier<int> get extZoneCountdownAuto =>
      bleProcess.extZoneCountdownAuto;

  ValueNotifier<int> get extZoneCountdownMan => bleProcess.extZoneCountdownMan;

  ValueNotifier<int> get extZoneReleaseTime => bleProcess.extZoneReleaseTime;

  ValueNotifier<int> get extZoneResetDelay => bleProcess.extZoneResetDelay;

  ValueNotifier<int> get extZoneAction => bleProcess.extZoneAction;

  ValueNotifier<String> get extZoneText => bleProcess.extZoneText;

  ValueNotifier<int> get isExtZoneEnabled => bleProcess.isExtZoneEnabled;

  ValueNotifier<int> get extZoneHoldMode => bleProcess.extZoneHoldMode;

  ValueNotifier<int> get isResetAllowed => bleProcess.isResetAllowed;

  ValueNotifier<int> get inputSetupGroup => bleProcess.inputSetupGroup;

  ValueNotifier<int> get inputSetupFunction => bleProcess.inputSetupFunction;

  ValueNotifier<bool> get isInputSetupEnabled => bleProcess.isInputSetupEnabled;

  ValueNotifier<bool> get isInputSetupTest => bleProcess.isInputSetupTest;

  ValueNotifier<bool> get isInputSetupInverted =>
      bleProcess.isInputSetupInverted;

  ValueNotifier<String> get inputSetupText => bleProcess.inputSetupText;

  ValueNotifier<String> get inputMode => bleProcess.inputMode;

  ValueNotifier<bool> get isRelayOneSetupEnabled =>
      bleProcess.isRelayOneSetupEnabled;
  ValueNotifier<bool> get isRelayOneSetupTest => bleProcess.isRelayOneSetupTest;
  ValueNotifier<String> get relayOneSetupOutputText =>
      bleProcess.relayOneSetupOutputText;
  ValueNotifier<String> get relayOneSetupDynamicText =>
      bleProcess.relayOneSetupDynamicText;
  ValueNotifier<int> get relayOneSetupGroup => bleProcess.relayOneSetupGroup;
  ValueNotifier<int> get relayOneSetupFunction =>
      bleProcess.relayOneSetupFunction;
  ValueNotifier<bool> get isRelayTwoSetupEnabled =>
      bleProcess.isRelayTwoSetupEnabled;
  ValueNotifier<bool> get isRelayTwoSetupTest => bleProcess.isRelayTwoSetupTest;
  ValueNotifier<String> get relayTwoSetupOutputText =>
      bleProcess.relayTwoSetupOutputText;
  ValueNotifier<String> get relayTwoSetupDynamicText =>
      bleProcess.relayTwoSetupDynamicText;
  ValueNotifier<int> get relayTwoSetupGroup => bleProcess.relayTwoSetupGroup;
  ValueNotifier<int> get relayTwoSetupFunction =>
      bleProcess.relayTwoSetupFunction;
  ValueNotifier<bool> get isRelayThreeSetupEnabled =>
      bleProcess.isRelayThreeSetupEnabled;
  ValueNotifier<bool> get isRelayThreeSetupTest =>
      bleProcess.isRelayThreeSetupTest;
  ValueNotifier<String> get relayThreeSetupOutputText =>
      bleProcess.relayThreeSetupOutputText;
  ValueNotifier<String> get relayThreeSetupDynamicText =>
      bleProcess.relayThreeSetupDynamicText;
  ValueNotifier<int> get relayThreeSetupGroup =>
      bleProcess.relayThreeSetupGroup;
  ValueNotifier<int> get relayThreeSetupFunction =>
      bleProcess.relayThreeSetupFunction;

  ValueNotifier<String> get relayOneMode => bleProcess.relayOneMode;

  ValueNotifier<String> get relayTwoMode => bleProcess.relayTwoMode;

  ValueNotifier<String> get relayThreeMode => bleProcess.relayThreeMode;

  ValueNotifier<bool> get isZoneOneSetupEnabled =>
      bleProcess.isZoneOneSetupEnabled;
  ValueNotifier<bool> get isZoneOneSetupTest => bleProcess.isZoneOneSetupTest;
  ValueNotifier<String> get zoneOneSetupText => bleProcess.zoneOneSetupText;
  ValueNotifier<int> get zoneOneSetupType => bleProcess.zoneOneSetupType;
  ValueNotifier<int> get zoneOneSetupDetectionMode =>
      bleProcess.zoneOneSetupDetectionMode;
  ValueNotifier<String> get zoneOneSetupMode => bleProcess.zoneOneSetupMode;
  ValueNotifier<String> get zoneOneSetupVerificationTime =>
      bleProcess.zoneOneSetupVerificationTime;

  ValueNotifier<bool> get isZoneTwoSetupEnabled =>
      bleProcess.isZoneTwoSetupEnabled;
  ValueNotifier<bool> get isZoneTwoSetupTest => bleProcess.isZoneTwoSetupTest;
  ValueNotifier<String> get zoneTwoSetupText => bleProcess.zoneTwoSetupText;
  ValueNotifier<int> get zoneTwoSetupType => bleProcess.zoneTwoSetupType;
  ValueNotifier<int> get zoneTwoSetupDetectionMode =>
      bleProcess.zoneTwoSetupDetectionMode;
  ValueNotifier<String> get zoneTwoSetupMode => bleProcess.zoneTwoSetupMode;
  ValueNotifier<String> get zoneTwoSetupVerificationTime =>
      bleProcess.zoneTwoSetupVerificationTime;

  ValueNotifier<bool> get isZoneThreeSetupEnabled =>
      bleProcess.isZoneThreeSetupEnabled;
  ValueNotifier<bool> get isZoneThreeSetupTest =>
      bleProcess.isZoneThreeSetupTest;
  ValueNotifier<String> get zoneThreeSetupText => bleProcess.zoneThreeSetupText;
  ValueNotifier<int> get zoneThreeSetupType => bleProcess.zoneThreeSetupType;
  ValueNotifier<int> get zoneThreeSetupDetectionMode =>
      bleProcess.zoneThreeSetupDetectionMode;
  ValueNotifier<String> get zoneThreeSetupMode => bleProcess.zoneThreeSetupMode;
  ValueNotifier<String> get zoneThreeSetupVerificationTime =>
      bleProcess.zoneThreeSetupVerificationTime;
  ValueNotifier<bool> get isZoneSetupFetchCommandActive =>
      bleProcess.isZoneSetupFetchCommandActive;
  ValueNotifier<bool> get isRadioSetupFetchCommandActive =>
      bleProcess.isRadioSetupFetchCommandActive;
  ValueNotifier<bool> get isRadioSetupEnabled => bleProcess.isRadioSetupEnabled;
  ValueNotifier<int> get radioSetupModule => bleProcess.radioSetupModule;
  ValueNotifier<String> get radioSetupName => bleProcess.radioSetupName;
  ValueNotifier<String> get radioSetupNo => bleProcess.radioSetupNo;
  ValueNotifier<bool> get isRadioSetupBooted => bleProcess.isRadioSetupBooted;
  ValueNotifier<bool> get isRadioSetupProgrammed =>
      bleProcess.isRadioSetupProgrammed;
  ValueNotifier<bool> get isRadioSetupServiced =>
      bleProcess.isRadioSetupServiced;
  ValueNotifier<bool> get isRadioSetupAdvertised =>
      bleProcess.isRadioSetupAdvertised;
  ValueNotifier<bool> get isRadioSetupConnected =>
      bleProcess.isRadioSetupConnected;
  ValueNotifier<bool> get isRadioSetupCommandApplyActive =>
      bleProcess.isRadioSetupCommandApplyActive;

  ValueNotifier<bool> get isModuleSetupFetchCommandActive =>
      bleProcess.isModuleSetupFetchCommandActive;

  ValueNotifier<int> get moduleNo => bleProcess.moduleNo;
  ValueNotifier<bool> get moduleEnabled => bleProcess.moduleEnabled;
  ValueNotifier<String> get moduleProduct => bleProcess.moduleProduct;
  ValueNotifier<int> get moduleId => bleProcess.moduleId;
  ValueNotifier<int> get moduleRevision => bleProcess.moduleRevision;
  ValueNotifier<String> get moduleHardware => bleProcess.moduleHardware;
  ValueNotifier<String> get moduleFirmware => bleProcess.moduleFirmware;
  ValueNotifier<String> get moduleDate => bleProcess.moduleDate;
  ValueNotifier<int> get moduleProtocol => bleProcess.moduleProtocol;
  ValueNotifier<bool> get isLBusSetupFetchCommandActive =>
      bleProcess.isLBusSetupFetchCommandActive;
  ValueNotifier<List<LBusSetupData>> get lBusSetupDataList =>
      bleProcess.lBusSetupDataList;
  ValueNotifier<bool> get isLBusSetupApplyCommandActive =>
      bleProcess.isLBusSetupApplyCommandActive;

  ValueNotifier<List<AccessCodeSetupData>> get accessCodeSetupDataList =>
      bleProcess.accessCodeSetupDataList;

  ValueNotifier<int> get sounderOneRelayFunctionGroup =>
      bleProcess.sounderOneRelayFunctionGroup;
  ValueNotifier<int> get sounderOneRelayFunction =>
      bleProcess.sounderOneRelayFunction;
  ValueNotifier<int> get sounderOneFunctionNo =>
      bleProcess.sounderOneFunctionNo;
  ValueNotifier<String> get sounderOneOutputText =>
      bleProcess.sounderOneOutputText;

  ValueNotifier<int> get sounderTwoRelayFunctionGroup =>
      bleProcess.sounderTwoRelayFunctionGroup;
  ValueNotifier<int> get sounderTwoRelayFunction =>
      bleProcess.sounderTwoRelayFunction;
  ValueNotifier<int> get sounderTwoFunctionNo =>
      bleProcess.sounderTwoFunctionNo;
  ValueNotifier<String> get sounderTwoOutputText =>
      bleProcess.sounderTwoOutputText;

  ValueNotifier<int> get sounderThreeRelayFunctionGroup =>
      bleProcess.sounderThreeRelayFunctionGroup;
  ValueNotifier<int> get sounderThreeRelayFunction =>
      bleProcess.sounderThreeRelayFunction;
  ValueNotifier<int> get sounderThreeFunctionNo =>
      bleProcess.sounderThreeFunctionNo;
  ValueNotifier<String> get sounderThreeOutputText =>
      bleProcess.sounderThreeOutputText;

  ValueNotifier<bool> get isSounderOneEnabled => bleProcess.isSounderOneEnabled;
  ValueNotifier<bool> get isSounderOneTest => bleProcess.isSounderOneTest;
  ValueNotifier<bool> get isSounderOneNormal => bleProcess.isSounderOneNormal;
  ValueNotifier<bool> get isSounderTwoEnabled => bleProcess.isSounderTwoEnabled;
  ValueNotifier<bool> get isSounderTwoTest => bleProcess.isSounderTwoTest;
  ValueNotifier<bool> get isSounderTwoNormal => bleProcess.isSounderTwoNormal;
  ValueNotifier<bool> get isSounderThreeEnabled =>
      bleProcess.isSounderThreeEnabled;
  ValueNotifier<bool> get isSounderThreeTest => bleProcess.isSounderThreeTest;
  ValueNotifier<bool> get isSounderThreeNormal =>
      bleProcess.isSounderThreeNormal;

  ValueNotifier<bool> get isSounderGeneralEnabled =>
      bleProcess.isSounderGeneralEnabled;
  ValueNotifier<bool> get isSounderGeneralTest =>
      bleProcess.isSounderGeneralTest;
  ValueNotifier<int> get sounderGeneralAction =>
      bleProcess.sounderGeneralAction;
  ValueNotifier<bool> get isSounderGeneralDelay =>
      bleProcess.isSounderGeneralDelay;
  ValueNotifier<int> get sounderGeneralDelay => bleProcess.sounderGeneralDelay;

  ValueNotifier<bool> get isZoneOneEnabled => bleProcess.isZoneOneEnabled;
  ValueNotifier<bool> get isZoneOneTest => bleProcess.isZoneOneTest;
  ValueNotifier<int> get zoneOneAction => bleProcess.zoneOneAction;
  ValueNotifier<bool> get isZoneTwoEnabled => bleProcess.isZoneTwoEnabled;
  ValueNotifier<bool> get isZoneTwoTest => bleProcess.isZoneTwoTest;
  ValueNotifier<int> get zoneTwoAction => bleProcess.zoneTwoAction;
  ValueNotifier<bool> get isZoneThreeEnabled => bleProcess.isZoneThreeEnabled;
  ValueNotifier<bool> get isZoneThreeTest => bleProcess.isZoneThreeTest;
  ValueNotifier<int> get zoneThreeAction => bleProcess.zoneThreeAction;
  ValueNotifier<bool> get isExtOutOneEnabled => bleProcess.isExtOutOneEnabled;
  ValueNotifier<bool> get isExtOutOneTest => bleProcess.isExtOutOneTest;
  ValueNotifier<int> get extoutOneCountdownAction =>
      bleProcess.extoutOneCountdownAction;
  ValueNotifier<int> get extoutOneHoldAction => bleProcess.extoutOneHoldAction;
  ValueNotifier<int> get extoutOneReleaseAction =>
      bleProcess.extoutOneReleaseAction;
  ValueNotifier<bool> get isExtOutTwoEnabled => bleProcess.isExtOutTwoEnabled;
  ValueNotifier<bool> get isExtOutTwoTest => bleProcess.isExtOutTwoTest;
  ValueNotifier<int> get extoutTwoCountdownAction =>
      bleProcess.extoutTwoCountdownAction;
  ValueNotifier<int> get extoutTwoHoldAction => bleProcess.extoutTwoHoldAction;
  ValueNotifier<int> get extoutTwoReleaseAction =>
      bleProcess.extoutTwoReleaseAction;
  ValueNotifier<bool> get isExtOutThreeEnabled =>
      bleProcess.isExtOutThreeEnabled;
  ValueNotifier<bool> get isExtOutThreeTest => bleProcess.isExtOutThreeTest;
  ValueNotifier<int> get extoutThreeCountdownAction =>
      bleProcess.extoutThreeCountdownAction;
  ValueNotifier<int> get extoutThreeHoldAction =>
      bleProcess.extoutThreeHoldAction;
  ValueNotifier<int> get extoutThreeReleaseAction =>
      bleProcess.extoutThreeReleaseAction;

  ValueNotifier<String> get sounderOneRelayOutputMode =>
      bleProcess.sounderOneRelayOutputMode;
  ValueNotifier<String> get sounderTwoRelayOutputMode =>
      bleProcess.sounderTwoRelayOutputMode;
  ValueNotifier<String> get sounderThreeRelayOutputMode =>
      bleProcess.sounderThreeRelayOutputMode;
  ValueNotifier<String> get sounderGeneralMode => bleProcess.sounderGeneralMode;

  ValueNotifier<String> get sounderZoneOneMode => bleProcess.sounderZoneOneMode;
  ValueNotifier<String> get sounderZoneTwoMode => bleProcess.sounderZoneTwoMode;
  ValueNotifier<String> get sounderZoneThreeMode =>
      bleProcess.sounderZoneThreeMode;

  ValueNotifier<String> get sounderExtOutOneMode =>
      bleProcess.sounderExtOutOneMode;
  ValueNotifier<String> get sounderExtOutTwoMode =>
      bleProcess.sounderExtOutTwoMode;
  ValueNotifier<String> get sounderExtOutThreeMode =>
      bleProcess.sounderExtOutThreeMode;

  ValueNotifier<int> get serviceDueYear => bleProcess.serviceDueYear;
  ValueNotifier<int> get serviceDueMonth => bleProcess.serviceDueMonth;
  ValueNotifier<int> get serviceDueDay => bleProcess.serviceDueDay;
  ValueNotifier<int> get serviceDueHour => bleProcess.serviceDueHour;
  ValueNotifier<int> get serviceDueMinute => bleProcess.serviceDueMinute;
  ValueNotifier<String> get serviceDueCompany => bleProcess.serviceDueCompany;
  ValueNotifier<String> get serviceDueContact => bleProcess.serviceDueContact;
  ValueNotifier<int> get serviceDueReminder => bleProcess.serviceDueReminder;

  ValueNotifier<int> get panelInfoPanelNo => bleProcess.panelInfoPanelNo;
  ValueNotifier<String> get panelInfoPanelName => bleProcess.panelInfoPanelName;
  ValueNotifier<int> get panelInfoYear => bleProcess.panelInfoYear;
  ValueNotifier<int> get panelInfoMonth => bleProcess.panelInfoMonth;
  ValueNotifier<int> get panelInfoDay => bleProcess.panelInfoDay;
  ValueNotifier<int> get panelInfoHour => bleProcess.panelInfoHour;
  ValueNotifier<int> get panelInfoMinute => bleProcess.panelInfoMinute;
  ValueNotifier<int> get panelInfoSecond => bleProcess.panelInfoSecond;

  ValueNotifier<int> get panelDateTimeHour => bleProcess.panelDateTimeHour;
  ValueNotifier<int> get panelDateTimeMinute => bleProcess.panelDateTimeMinute;
  ValueNotifier<int> get panelDateTimeSecond => bleProcess.panelDateTimeSecond;
  ValueNotifier<int> get panelDateTimeDay => bleProcess.panelDateTimeDay;
  ValueNotifier<int> get panelDateTimeMonth => bleProcess.panelDateTimeMonth;
  ValueNotifier<int> get panelDateTimeYear => bleProcess.panelDateTimeYear;
  ValueNotifier<int> get panelInfoEventReminderDelay =>
      bleProcess.panelInfoEventReminderDelay;

  ValueNotifier<int> get generalModuleLvlTimeOut =>
      bleProcess.generalModuleLvlTimeOut;
  ValueNotifier<int> get generalModuleSilenceBuzzerLvl =>
      bleProcess.generalModuleSilenceBuzzerLvl;
  ValueNotifier<int> get generalModuleSilenceSounderLvl =>
      bleProcess.generalModuleSilenceSounderLvl;
  ValueNotifier<int> get generalModuleResetLvl =>
      bleProcess.generalModuleResetLvl;
  ValueNotifier<int> get generalModuleFaultLatching =>
      bleProcess.generalModuleFaultLatching;

  ValueNotifier<String> get receivedPanelName => bleProcess.receivedPanelName;
  ValueNotifier<String> get receivedPanelId => bleProcess.receivedPanelId;

  void resetProtocolState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolExtOutState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolInputSetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolRelaySetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolZoneSetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolRadioSetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolModuleSetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolLBusSetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolSounderSetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolPanelDateTimeState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolSystemConfigState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolServiceDueState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolAccessCodeSetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolPanelInfoSetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolGeneralModuleSetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetProtocolAdcSetupState() {
    u8TxPktCnt = 0;
    u8RxPktCnt = 0;
    receivedPollCount = 0;
    _pollInFlight = false;
    otaProcessState = OtaProcessState.sendNetworkPacket;
  }

  void resetFirmwareState() {
    bleCurrentState = BleStates.SEND_START_FIRMWARE_PACKET;
    bleStateMachineState = BleStates.SEND_START_FIRMWARE_PACKET;
    currentOperationMode = BleOperationMode.firmwareUpgrade;
  }

  void setFirmwareState(BleStates state) {
    bleCurrentState = state;
    bleStateMachineState = state;
    currentOperationMode = BleOperationMode.firmwareUpgrade;
  }

  void resetLogRetrievalState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.logRetrieval;
  }

  void resetLiveEventsRetrievalState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.logRetrieval;
  }

  void resetExtOutState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.extOutFetch;
  }

  void resetInputSetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.inputSetupFetch;
  }

  void resetRelaySetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.relaySetupFetch;
  }

  void resetRadioSetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.radioSetupFetch;
  }

  void resetModuleSetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.moduleSetupFetch;
  }

  void resetLBusSetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.lBusSetupFetch;
  }

  void resetZoneSetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.zoneSetupFetch;
  }

  void resetSounderSetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.sounderSetupFetch;
  }

  void resetPanelDateTimeState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.panelDateTimeApply;
  }

  void resetServiceDueState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.serviceDueFetch;
  }

  void resetAccessCodeSetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.accessCodeSetupFetch;
  }

  void resetPanelInfoSetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.panelInfoSetupFetch;
  }

  void resetGeneralModuleSetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.generalModuleSetupFetch;
  }

  void resetAdcSetupState() {
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    _pollInFlight = false;
    receivedPollCount = 0;
    currentOperationMode = BleOperationMode.adcSetupFetch;
  }

  Future<void> startLogRetrieval() async {
    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.logRetrieval;

    resetLogRetrievalState();
    resetProtocolState();
    bleProcess.resetProcessState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.PROCESS_PANEL_EVT_LOG_READ;
    bleStateMachineState = BleStates.PROCESS_PANEL_EVT_LOG_READ;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    Get.find<BleLogController>().sendNetworkPacket();
  }

  Future<void> startSessionAccessCodeValidation() async {
    bleProcess.receivedSystemConfigCrc.value = null;
    bleProcess.receivedPanelId.value = '';
    if (DemoBle.enabled) {
      await Future.delayed(DemoBle.stepDelay);
      final code = accessKey.value.trim();
      if (code == DemoBle.engineeringAccessCode) {
        bleProcess.sessionAccessLevel.value =
            BleConstants.accessKeyLevel.level4;
        bleProcess.isAccessKeyValid.value = true;
        bleProcess.processDesc.value = '';
      } else if (code == DemoBle.accessCode) {
        bleProcess.sessionAccessLevel.value =
            BleConstants.accessKeyLevel.level2;
        bleProcess.isAccessKeyValid.value = true;
        bleProcess.processDesc.value = '';
      } else {
        bleProcess.sessionAccessLevel.value = BleConstants.accessKeyLevel.wrong;
        bleProcess.isAccessKeyValid.value = false;
        bleProcess.processDesc.value = StringConstants.wrongPassword;
      }
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    resetProtocolState();
    bleProcess.resetProcessState();
    bleProcess.isSessionAccessCodeValidationOnly = true;
    bleProcess.isOtaCompleted = false;
    bleProcess.processNextOtaFrame = true;
    bleCurrentState = BleStates.IDLE;
    bleStateMachineState = BleStates.IDLE;
    otaProcessState = OtaProcessState.sendAccessKeyPacket;
    bleProcess.processDesc.value = StringConstants.validating;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendAccessKeyPkt();
  }

  Future<void> startLiveEventsRetrieval() async {
    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    await bleProcess.beginLiveEvents();
  }

  Future<void> stopLiveEventsRetrieval() async {
    await bleProcess.stopLiveEvents();
  }

  Future<void> startExtOutFetch() async {
    if (DemoBle.enabled) {
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [StringConstants.downloadExtOutSetup],
        done: bleProcess.isExtOutFetchDone,
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.extOutFetch;

    resetExtOutState();
    resetProtocolExtOutState();
    bleProcess.resetProcessExtOutState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_EXT_OUT_SETUP_CMD_FETCH_PACKET;
    bleStateMachineState = BleStates.SEND_EXT_OUT_SETUP_CMD_FETCH_PACKET;
    currentOperationMode = BleOperationMode.extOutFetch;
    otaProcessState = OtaProcessState.sendExtOutSetupFetchCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForExtCmdFetchRes = 1;
    bleProcess.isExtOutFetchDone.value = false;
    bleProcess.processDesc.value = StringConstants.downloadExtOutSetup;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendExtOutSetupFetchCmdPkt();
  }

  Future<void> startExtOutApply() async {
    if (DemoBle.enabled) {
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [StringConstants.applyingExtOutSetup],
        done: bleProcess.isExtOutApplyDone,
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    resetExtOutState();
    resetProtocolExtOutState();
    bleProcess.resetProcessExtOutState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_EXT_OUT_SETUP_CMD_APPLY_PACKET;
    bleStateMachineState = BleStates.SEND_EXT_OUT_SETUP_CMD_APPLY_PACKET;
    currentOperationMode = BleOperationMode.extOutApply;
    otaProcessState = OtaProcessState.sendExtOutSetupApplyCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForExtCmdApplyRes = 1;
    bleProcess.isExtOutApplyDone.value = false;
    bleProcess.processDesc.value = StringConstants.applyingExtOutSetup;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendExtOutSetupApplyCmdPkt();
  }

  Future<void> startInputSetupFetch() async {
    if (DemoBle.enabled) {
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [StringConstants.downloadInputSetup],
        done: bleProcess.isInputSetupFetchDone,
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.inputSetupFetch;

    resetInputSetupState();
    resetProtocolInputSetupState();
    bleProcess.resetProcessInputSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_INPUT_SETUP_CMD_FETCH_PACKET;
    bleStateMachineState = BleStates.SEND_INPUT_SETUP_CMD_FETCH_PACKET;
    otaProcessState = OtaProcessState.sendInputSetupFetchCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForInputSetupFetchRes = 1;
    bleProcess.isInputSetupFetchDone.value = false;
    bleProcess.processDesc.value = StringConstants.downloadInputSetup;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendInputSetupFetchCmdPkt();
  }

  Future<void> startInputSetupApply() async {
    if (DemoBle.enabled) {
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [StringConstants.applyingInputSetup],
        done: bleProcess.isInputSetupApplyDone,
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.inputSetupApply;

    resetInputSetupState();
    resetProtocolInputSetupState();
    bleProcess.resetProcessInputSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_INPUT_SETUP_CMD_APPLY_PACKET;
    bleStateMachineState = BleStates.SEND_INPUT_SETUP_CMD_APPLY_PACKET;
    otaProcessState = OtaProcessState.sendInputSetupApplyCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForInputSetupApplyRes = 1;
    bleProcess.isInputSetupApplyDone.value = false;
    bleProcess.processDesc.value = StringConstants.applyingInputSetup;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendInputSetupApplyCmdPkt();
  }

  Future<void> startRelaySetupFetch() async {
    if (DemoBle.enabled) {
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [
          '${StringConstants.downloadingRelay} 1/3',
          '${StringConstants.downloadingRelay} 2/3',
          '${StringConstants.downloadingRelay} 3/3',
        ],
        done: bleProcess.isRelaySetupFetchDone,
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.relaySetupFetch;

    resetRelaySetupState();
    resetProtocolRelaySetupState();
    bleProcess.resetProcessRelaySetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_RELAY_SETUP_CMD_FETCH_PACKET;
    bleStateMachineState = BleStates.SEND_RELAY_SETUP_CMD_FETCH_PACKET;
    currentOperationMode = BleOperationMode.relaySetupFetch;
    otaProcessState = OtaProcessState.sendRelaySetupFetchCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForRelaySetupFetchRes = 1;
    bleProcess.relaySetupFetchCommandStep = 1;
    bleProcess.isRelaySetupFetchDone.value = false;
    bleProcess.processDesc.value = "${StringConstants.downloadingRelay} 1/3";
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendRelaySetupFetchFirstCmdPkt();
  }

  Future<void> startRelaySetupApply() async {
    if (DemoBle.enabled) {
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [
          '${StringConstants.applyingRelay} 1/3',
          '${StringConstants.applyingRelay} 2/3',
          '${StringConstants.applyingRelay} 3/3',
        ],
        done: bleProcess.isRelaySetupApplyDone,
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.relaySetupApply;

    resetRelaySetupState();
    resetProtocolRelaySetupState();
    bleProcess.resetProcessRelaySetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_RELAY_SETUP_CMD_APPLY_PACKET;
    bleStateMachineState = BleStates.SEND_RELAY_SETUP_CMD_APPLY_PACKET;
    currentOperationMode = BleOperationMode.relaySetupApply;
    otaProcessState = OtaProcessState.sendRelaySetupApplyCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForRelaySetupApplyRes = 1;
    bleProcess.relaySetupApplyCommandStep = 1;
    bleProcess.isRelaySetupApplyDone.value = false;
    bleProcess.processDesc.value = "${StringConstants.applyingRelay} 1/3";
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendRelaySetupApplyFirstCmdPkt();
  }

  Future<void> startZoneSetupFetch() async {
    if (DemoBle.enabled) {
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [
          '${StringConstants.downloadingZone} 1/3',
          '${StringConstants.downloadingZone} 2/3',
          '${StringConstants.downloadingZone} 3/3',
        ],
        done: bleProcess.isZoneSetupFetchDone,
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.zoneSetupFetch;

    resetZoneSetupState();
    resetProtocolZoneSetupState();
    bleProcess.resetProcessZoneSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_ZONE_SETUP_CMD_FETCH_PACKET;
    bleStateMachineState = BleStates.SEND_ZONE_SETUP_CMD_FETCH_PACKET;
    currentOperationMode = BleOperationMode.zoneSetupFetch;
    otaProcessState = OtaProcessState.sendZoneSetupFetchCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForZoneSetupFetchRes = 1;
    bleProcess.zoneSetupFetchCommandStep = 1;
    bleProcess.isZoneSetupFetchDone.value = false;
    bleProcess.processDesc.value = "${StringConstants.downloadingZone} 1/3";
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendZoneSetupFetchFirstCmdPkt();
  }

  Future<void> startZoneSetupApply() async {
    if (DemoBle.enabled) {
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [
          '${StringConstants.applyingZone} 1/3',
          '${StringConstants.applyingZone} 2/3',
          '${StringConstants.applyingZone} 3/3',
        ],
        done: bleProcess.isZoneSetupApplyDone,
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    resetZoneSetupState();
    resetProtocolZoneSetupState();
    bleProcess.resetProcessZoneSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_ZONE_SETUP_CMD_APPLY_PACKET;
    bleStateMachineState = BleStates.SEND_ZONE_SETUP_CMD_APPLY_PACKET;
    currentOperationMode = BleOperationMode.zoneSetupApply;
    otaProcessState = OtaProcessState.sendZoneSetupApplyCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForZoneSetupApplyRes = 1;
    bleProcess.zoneSetupApplyCommandStep = 1;
    bleProcess.isZoneSetupApplyDone.value = false;
    bleProcess.processDesc.value = "${StringConstants.applyingZone} 1/3";
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendZoneSetupApplyFirstCmdPkt();
  }

  Future<void> startRadioSetupFetch() async {
    if (DemoBle.enabled) {
      await DemoBle.runPasswordCommand(
        process: bleProcess,
        steps: [StringConstants.downloadingRadio],
        finish: () {
          bleProcess.isRadioSetupFetchCommandActive.value = false;
          bleProcess.isAccessKeyValid.value = true;
        },
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.radioSetupFetch;

    resetRadioSetupState();
    resetProtocolRadioSetupState();
    bleProcess.resetProcessRadioSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_RADIO_SETUP_CMD_FETCH_PACKET;
    bleStateMachineState = BleStates.SEND_RADIO_SETUP_CMD_FETCH_PACKET;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    Get.find<BleLogController>().sendNetworkPacket();
  }

  Future<void> startRadioSetupApply() async {
    if (DemoBle.enabled) {
      await DemoBle.runPasswordCommand(
        process: bleProcess,
        steps: [StringConstants.applyingRadio],
        finish: () {
          bleProcess.isRadioSetupCommandApplyActive.value = false;
          bleProcess.isRadioSetupApplyDone.value = true;
          bleProcess.isAccessKeyValid.value = true;
        },
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.radioSetupApply;

    resetRadioSetupState();
    resetProtocolRadioSetupState();
    bleProcess.resetProcessRadioSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_RADIO_SETUP_CMD_APPLY_PACKET;
    bleStateMachineState = BleStates.SEND_RADIO_SETUP_CMD_APPLY_PACKET;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    Get.find<BleLogController>().sendNetworkPacket();
  }

  Future<void> startModuleSetupFetch() async {
    if (DemoBle.enabled) {
      await DemoBle.runPasswordCommand(
        process: bleProcess,
        steps: [StringConstants.downloadingModule],
        finish: () {
          bleProcess.isModuleSetupFetchCommandActive.value = false;
          bleProcess.isAccessKeyValid.value = true;
        },
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.moduleSetupFetch;

    resetModuleSetupState();
    resetProtocolModuleSetupState();
    bleProcess.resetProcessModuleSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_MODULE_SETUP_CMD_FETCH_PACKET;
    bleStateMachineState = BleStates.SEND_MODULE_SETUP_CMD_FETCH_PACKET;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    Get.find<BleLogController>().sendNetworkPacket();
  }

  Future<void> startLBusSetupFetch() async {
    if (DemoBle.enabled) {
      await DemoBle.runPasswordCommand(
        process: bleProcess,
        stepDelay: DemoBle.fastStepDelay,
        steps: [
          for (var bus = 1; bus <= 31; bus++)
            '${StringConstants.downloadingLBus} $bus/31',
        ],
        finish: () {
          bleProcess.isLBusSetupFetchCommandActive.value = false;
          bleProcess.isAccessKeyValid.value = true;
        },
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.lBusSetupFetch;

    resetLBusSetupState();
    resetProtocolLBusSetupState();
    bleProcess.resetProcessLBusSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_L_BUS_SETUP_CMD_FETCH_PACKET;
    bleStateMachineState = BleStates.SEND_L_BUS_SETUP_CMD_FETCH_PACKET;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    Get.find<BleLogController>().sendNetworkPacket();
  }

  Future<void> startLBusSetupApply() async {
    if (DemoBle.enabled) {
      await DemoBle.runPasswordCommand(
        process: bleProcess,
        stepDelay: DemoBle.fastStepDelay,
        steps: [
          for (var bus = 1; bus <= 31; bus++)
            '${StringConstants.applyingLBus} $bus/31',
        ],
        finish: () {
          bleProcess.isLBusSetupApplyCommandActive.value = false;
          bleProcess.isLBusSetupApplyDone.value = true;
          bleProcess.isAccessKeyValid.value = true;
        },
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.lBusSetupApply;

    resetLBusSetupState();
    resetProtocolLBusSetupState();
    bleProcess.resetProcessLBusSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_L_BUS_SETUP_CMD_APPLY_PACKET;
    bleStateMachineState = BleStates.SEND_L_BUS_SETUP_CMD_APPLY_PACKET;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    Get.find<BleLogController>().sendNetworkPacket();
  }

  Future<void> startSounderSetupFetch() async {
    if (DemoBle.enabled) {
      bleProcess.isSounderSetupFetchDone.value = false;
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [StringConstants.downloadingSounder],
        done: bleProcess.isSounderSetupFetchDone,
      );
      bleProcess.isSounderSetupFetchCommandActive.value = false;
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    resetSounderSetupState();
    resetProtocolSounderSetupState();
    bleProcess.resetProcessSounderSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_SOUNDER_SETUP_CMD_FETCH_PACKET;
    bleStateMachineState = BleStates.SEND_SOUNDER_SETUP_CMD_FETCH_PACKET;
    currentOperationMode = BleOperationMode.sounderSetupFetch;
    otaProcessState = OtaProcessState.sendSounderSetupFetchCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForSounderSetupFetchRes = 1;
    bleProcess.sounderSetupFetchRelayCommandStep = 1;
    bleProcess.isSounderSetupFetchDone.value = false;
    bleProcess.processDesc.value = StringConstants.downloadingSounder;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendSounderSetupFetchCmdPkt();
  }

  Future<void> startSounderSetupApply() async {
    if (DemoBle.enabled) {
      SounderSetupPayloadDebug.printApplyFrames(this);
      bleProcess.isSounderSetupApplyDone.value = false;
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [StringConstants.applyingSounder],
        done: bleProcess.isSounderSetupApplyDone,
      );
      bleProcess.isSounderSetupApplyCommandActive.value = false;
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    resetSounderSetupState();
    resetProtocolSounderSetupState();
    bleProcess.resetProcessSounderSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_SOUNDER_SETUP_CMD_APPLY_PACKET;
    bleStateMachineState = BleStates.SEND_SOUNDER_SETUP_CMD_APPLY_PACKET;
    currentOperationMode = BleOperationMode.sounderSetupApply;
    otaProcessState = OtaProcessState.sendSounderSetupApplyCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForSounderSetupApplyRes = 1;
    bleProcess.sounderSetupApplyRelayCommandStep = 1;
    bleProcess.isSounderSetupApplyDone.value = false;
    bleProcess.processDesc.value = StringConstants.applyingSounder;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendSounderSetupApplyCmdPkt();
  }

  Future<void> startPanelDateTimeApply() async {
    if (DemoBle.enabled) {
      await DemoBle.runPasswordCommand(
        process: bleProcess,
        steps: [StringConstants.applyingDateTime],
        finish: () {
          bleProcess.isPanelDateTimeApplyCommandActive.value = false;
          bleProcess.isPanelDateTimeApplyDone.value = true;
          bleProcess.isAccessKeyValid.value = true;
        },
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    resetPanelDateTimeState();
    resetProtocolPanelDateTimeState();
    bleProcess.resetProcessPanelDateTimeState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_PANEL_DATE_TIME_CMD_APPLY_PACKET;
    bleStateMachineState = BleStates.SEND_PANEL_DATE_TIME_CMD_APPLY_PACKET;
    currentOperationMode = BleOperationMode.panelDateTimeApply;
    otaProcessState = OtaProcessState.sendPanelDateTimeApplyCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForPanelDateTimeApplyRes = 1;
    bleProcess.isPanelDateTimeApplyDone.value = false;
    bleProcess.processDesc.value = StringConstants.applyingDateTime;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendPanelDateTimeApplyCmdPkt();
  }

  Future<void> ensureSystemConfigMtu() async {
    if (isUsbLink) {
      negotiatedAttMtu = 512;
      return;
    }
    if (negotiatedAttMtu >= 512) return;
    final deviceId =
        selectedDevice?.id ??
        (connectedDeviceId.value.isNotEmpty ? connectedDeviceId.value : null);
    if (deviceId == null || deviceId.isEmpty) return;
    negotiatedAttMtu = await flutterReactiveBle.requestMtu(
      deviceId: deviceId,
      mtu: 512,
    );
  }

  /// Config bytes that fit in one reply at [attMtu].
  static int pullChunkBytesForMtu(int attMtu) {
    return _commandDataBudgetForMtu(attMtu);
  }

  /// Config bytes that fit in one upload after the 4-byte sequence and size.
  static int pushChunkBytesForMtu(int attMtu) {
    final budget = _commandDataBudgetForMtu(attMtu);
    if (budget <= SystemConfigPayload.pushChunkHeaderBytes) return 0;
    return budget - SystemConfigPayload.pushChunkHeaderBytes;
  }

  int systemConfigPullChunkBytes() => pullChunkBytesForMtu(negotiatedAttMtu);

  int systemConfigPushChunkBytes() => pushChunkBytesForMtu(negotiatedAttMtu);

  static int _commandDataBudgetForMtu(int attMtu) {
    if (attMtu <= BLE_ATT_HEADER_SIZE) return 0;
    final writeBudget = attMtu - BLE_ATT_HEADER_SIZE;
    if (writeBudget <= BLE_FRAME_FILED_SIZE) return 0;
    final tsBudget = writeBudget - BLE_FRAME_FILED_SIZE;
    if (tsBudget <= TsFrame.overhead) return 0;
    return tsBudget - TsFrame.overhead;
  }

  Future<void> startSystemConfigFetch({bool previewOnly = false}) async {
    if (DemoBle.enabled) {
      final infoFrame = buildSystemConfigInfoFrame(previewOnly: true);
      SystemConfigPayloadDebug.printFrame(infoFrame, 'system-config-info');
      bleProcess.prepareSystemConfigTransfer(previewOnly: previewOnly);
      bleProcess.isSystemConfigFetchDone.value = false;
      bleProcess.isSystemConfigFetchCommandActive.value = true;
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [StringConstants.downloadingSystemConfig],
        done: bleProcess.isSystemConfigFetchDone,
      );
      if (previewOnly) {
        bleProcess.previewSystemConfigBytes =
            bleProcess.retainedSystemConfigBytes ??
            SystemConfigPayload.fromBleProcess(bleProcess).toBytes();
        bleProcess.systemConfigPreviewOnly = false;
      }
      bleProcess.isSystemConfigFetchCommandActive.value = false;
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    resetProtocolSystemConfigState();
    bleProcess.prepareSystemConfigTransfer(previewOnly: previewOnly);

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    await bleProcess.beginSystemConfigDownload(previewOnly: previewOnly);
  }

  Future<void> startSystemConfigApply() async {
    if (DemoBle.enabled) {
      SystemConfigPayloadDebug.printPushFrames(this);
      bleProcess.isSystemConfigApplyDone.value = false;
      bleProcess.isSystemConfigApplyCommandActive.value = true;
      final chunkBytes =
          systemConfigPushChunkBytes() > 0
              ? systemConfigPushChunkBytes()
              : BleManager.pushChunkBytesForMtu(512);
      final chunkCount =
          SystemConfigPayload.pushChunks(
            SystemConfigPayload.fromBleProcess(bleProcess).toBytes(),
            chunkBytes: chunkBytes,
          ).length;
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: [
          for (var i = 0; i < chunkCount; i++)
            '${StringConstants.applyingSystemConfig} ${i + 1}/$chunkCount',
        ],
        done: bleProcess.isSystemConfigApplyDone,
      );
      bleProcess.isSystemConfigApplyCommandActive.value = false;
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    resetProtocolSystemConfigState();
    bleProcess.prepareSystemConfigTransfer();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    await bleProcess.beginSystemConfigUpload();
  }

  Future<void> _beginPanelPropertiesFetch({
    required BleOperationMode operationMode,
    required BleStates bleState,
    required void Function() reset,
    required String processDesc,
  }) async {
    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = operationMode;
    reset();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = bleState;
    bleStateMachineState = bleState;
    currentOperationMode = operationMode;
    otaProcessState = OtaProcessState.sendPanelPropertiesSetupFetchCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForPanelPropertiesFetchRes = 1;
    bleProcess.isPanelPropertiesFetchDone.value = false;
    bleProcess.processDesc.value = processDesc;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendPanelPropertiesSetupFetchCmdPkt();
  }

  Future<void> _beginPanelPropertiesApply({
    required BleOperationMode operationMode,
    required BleStates bleState,
    required void Function() reset,
    required String processDesc,
  }) async {
    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    reset();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = bleState;
    bleStateMachineState = bleState;
    currentOperationMode = operationMode;
    otaProcessState = OtaProcessState.sendPanelPropertiesSetupApplyCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForPanelPropertiesApplyRes = 1;
    bleProcess.isPanelPropertiesApplyDone.value = false;
    bleProcess.processDesc.value = processDesc;
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendPanelPropertiesSetupApplyCmdPkt();
  }

  Future<void> _demoPanelPropertiesFetch({
    required String step,
    required void Function() clearActive,
  }) async {
    bleProcess.isPanelPropertiesFetchDone.value = false;
    await DemoBle.runSteppedCommand(
      process: bleProcess,
      steps: [step],
      done: bleProcess.isPanelPropertiesFetchDone,
    );
    clearActive();
    bleProcess.isAccessKeyValid.value = true;
  }

  Future<void> _demoPanelPropertiesApply({
    required String step,
    required void Function() clearActive,
    required ValueNotifier<bool> applyDone,
  }) async {
    bleProcess.isPanelPropertiesApplyDone.value = false;
    applyDone.value = false;
    await DemoBle.runSteppedCommand(
      process: bleProcess,
      steps: [step],
      done: bleProcess.isPanelPropertiesApplyDone,
    );
    applyDone.value = true;
    clearActive();
    bleProcess.isAccessKeyValid.value = true;
  }

  Future<void> startServiceDueFetch() async {
    if (DemoBle.enabled) {
      await _demoPanelPropertiesFetch(
        step: StringConstants.downloadingServiceDue,
        clearActive:
            () => bleProcess.isServiceDueFetchCommandActive.value = false,
      );
      return;
    }

    await _beginPanelPropertiesFetch(
      operationMode: BleOperationMode.serviceDueFetch,
      bleState: BleStates.SEND_SERVICE_DUE_SETUP_CMD_FETCH_PACKET,
      reset: () {
        resetServiceDueState();
        resetProtocolServiceDueState();
        bleProcess.resetProcessServiceDueState();
      },
      processDesc: StringConstants.downloadingServiceDue,
    );
  }

  Future<void> startServiceDueApply() async {
    if (DemoBle.enabled) {
      await _demoPanelPropertiesApply(
        step: StringConstants.applyingServiceDue,
        clearActive:
            () => bleProcess.isServiceDueApplyCommandActive.value = false,
        applyDone: bleProcess.isServiceDueApplyDone,
      );
      return;
    }

    await _beginPanelPropertiesApply(
      operationMode: BleOperationMode.serviceDueApply,
      bleState: BleStates.SEND_SERVICE_DUE_SETUP_CMD_APPLY_PACKET,
      reset: () {
        resetServiceDueState();
        resetProtocolServiceDueState();
        bleProcess.resetProcessServiceDueState();
      },
      processDesc: StringConstants.applyingServiceDue,
    );
  }

  List<String> _accessCodeProgressSteps(String label) {
    return List.generate(8, (index) => '$label ${index + 1}/8');
  }

  Future<void> startAccessCodeSetupFetch() async {
    if (DemoBle.enabled) {
      bleProcess.isAccessCodeSetupFetchDone.value = false;
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: _accessCodeProgressSteps(
          StringConstants.downloadingAccessCodeOne,
        ),
        done: bleProcess.isAccessCodeSetupFetchDone,
      );
      bleProcess.isAccessCodeSetupFetchCommandActive.value = false;
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    resetAccessCodeSetupState();
    resetProtocolAccessCodeSetupState();
    bleProcess.resetProcessAccessCodeSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_ACCESS_CODE_SETUP_CMD_FETCH_PACKET;
    bleStateMachineState = BleStates.SEND_ACCESS_CODE_SETUP_CMD_FETCH_PACKET;
    currentOperationMode = BleOperationMode.accessCodeSetupFetch;
    otaProcessState = OtaProcessState.sendAccessCodeSetupFetchCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForAccessCodeSetupFetchRes = 1;
    bleProcess.accessCodeSetupFetchCommandStep = 1;
    bleProcess.isAccessCodeSetupFetchDone.value = false;
    bleProcess.processDesc.value =
        "${StringConstants.downloadingAccessCodeOne} 1/8";
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendAccessCodeSetupFetchCmdPkt(accessCodeNo: 1);
  }

  Future<void> startAccessCodeSetupApply() async {
    if (DemoBle.enabled) {
      bleProcess.isAccessCodeSetupApplyDone.value = false;
      await DemoBle.runSteppedCommand(
        process: bleProcess,
        steps: _accessCodeProgressSteps(StringConstants.applyingAccessCodeOne),
        done: bleProcess.isAccessCodeSetupApplyDone,
      );
      bleProcess.isAccessCodeSetupApplyCommandActive.value = false;
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    resetAccessCodeSetupState();
    resetProtocolAccessCodeSetupState();
    bleProcess.resetProcessAccessCodeSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_ACCESS_CODE_SETUP_CMD_APPLY_PACKET;
    bleStateMachineState = BleStates.SEND_ACCESS_CODE_SETUP_CMD_APPLY_PACKET;
    currentOperationMode = BleOperationMode.accessCodeSetupApply;
    otaProcessState = OtaProcessState.sendAccessCodeSetupApplyCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForAccessCodeSetupApplyRes = 1;
    bleProcess.accessCodeSetupApplyCommandStep = 1;
    bleProcess.isAccessCodeSetupApplyDone.value = false;
    bleProcess.processDesc.value =
        "${StringConstants.applyingAccessCodeOne} 1/8";
    bleProcess.startOtherPacketsRxTimeout(timeout: const Duration(seconds: 5));
    bleProcess.startRxTimeout();
    await sendAccessCodeSetupApplyCmdPkt(accessCodeNo: 1);
  }

  Future<void> startPanelInfoSetupFetch() async {
    if (DemoBle.enabled) {
      await _demoPanelPropertiesFetch(
        step: StringConstants.downloadingPanelInfo,
        clearActive:
            () => bleProcess.isPanelInfoSetupFetchCommandActive.value = false,
      );
      return;
    }

    await _beginPanelPropertiesFetch(
      operationMode: BleOperationMode.panelInfoSetupFetch,
      bleState: BleStates.SEND_PANEL_INFO_SETUP_CMD_FETCH_PACKET,
      reset: () {
        resetPanelInfoSetupState();
        resetProtocolPanelInfoSetupState();
        bleProcess.resetProcessPanelInfoSetupState();
      },
      processDesc: StringConstants.downloadingPanelInfo,
    );
  }

  Future<void> startPanelInfoSetupApply() async {
    if (DemoBle.enabled) {
      await _demoPanelPropertiesApply(
        step: StringConstants.applyingPanelInfo,
        clearActive:
            () => bleProcess.isPanelInfoSetupApplyCommandActive.value = false,
        applyDone: bleProcess.isPanelInfoSetupApplyDone,
      );
      return;
    }

    await _beginPanelPropertiesApply(
      operationMode: BleOperationMode.panelInfoSetupApply,
      bleState: BleStates.SEND_PANEL_INFO_SETUP_CMD_APPLY_PACKET,
      reset: () {
        resetPanelInfoSetupState();
        resetProtocolPanelInfoSetupState();
        bleProcess.resetProcessPanelInfoSetupState();
      },
      processDesc: StringConstants.applyingPanelInfo,
    );
  }

  Future<void> startGeneralModuleSetupFetch() async {
    if (DemoBle.enabled) {
      await _demoPanelPropertiesFetch(
        step: StringConstants.downloadingGeneralModule,
        clearActive:
            () =>
                bleProcess.isGeneralModuleSetupFetchCommandActive.value = false,
      );
      return;
    }

    await _beginPanelPropertiesFetch(
      operationMode: BleOperationMode.generalModuleSetupFetch,
      bleState: BleStates.SEND_GENERAL_MODULE_SETUP_CMD_FETCH_PACKET,
      reset: () {
        resetGeneralModuleSetupState();
        resetProtocolGeneralModuleSetupState();
        bleProcess.resetProcessGeneralModuleSetupState();
      },
      processDesc: StringConstants.downloadingGeneralModule,
    );
  }

  Future<void> startGeneralModuleSetupApply() async {
    if (DemoBle.enabled) {
      await _demoPanelPropertiesApply(
        step: StringConstants.applyingGeneralModuleTimeOut,
        clearActive:
            () =>
                bleProcess.isGeneralModuleSetupApplyCommandActive.value = false,
        applyDone: bleProcess.isGeneralModuleSetupApplyDone,
      );
      return;
    }

    await _beginPanelPropertiesApply(
      operationMode: BleOperationMode.generalModuleSetupApply,
      bleState: BleStates.SEND_GENERAL_MODULE_SETUP_CMD_APPLY_PACKET,
      reset: () {
        resetGeneralModuleSetupState();
        resetProtocolGeneralModuleSetupState();
        bleProcess.resetProcessGeneralModuleSetupState();
      },
      processDesc: StringConstants.applyingGeneralModuleTimeOut,
    );
  }

  Future<void> startAdcSetupFetch() async {
    if (DemoBle.enabled) {
      await DemoBle.runPasswordCommand(
        process: bleProcess,
        steps: [StringConstants.downloadingAdcSetup],
        finish: () {
          bleProcess.isAdcSetupFetchCommandActive.value = false;
          bleProcess.isAccessKeyValid.value = true;
          bleProcess.processDesc.value = StringConstants.adcSetupFetchCompleted;
        },
      );
      return;
    }

    if (!isConnected) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    if (notifyChar == null || writeChar == null) {
      throw Exception(StringConstants.bleCharNotInit);
    }

    currentOperationMode = BleOperationMode.adcSetupFetch;

    resetAdcSetupState();
    resetProtocolAdcSetupState();
    bleProcess.resetProcessAdcSetupState();

    if (_notifySub == null) {
      throw Exception(StringConstants.bleHandshakeIncomplete);
    }

    bleCurrentState = BleStates.SEND_ADC_SETUP_CMD_FETCH_PACKET;
    bleStateMachineState = BleStates.SEND_ADC_SETUP_CMD_FETCH_PACKET;
    otaProcessState = OtaProcessState.sendAdcSetupFetchCmdPkt;
    bleProcess.isNetworkPacketProcess.value = false;
    bleProcess.checkForAdcSetupFetchRes = 1;
    bleProcess.processDesc.value = StringConstants.downloadingAdcSetup;
    bleProcess.startRxTimeout();
    await sendDiagnosticsSetupFetchCmdPkt();
  }

  Future<void> safeDisconnect() async {
    final deviceId = connectedDeviceId.value;
    if (deviceId.isEmpty) return;

    try {
      bleProcess.cancelRxTimeout();
      await disconnectHandler(deviceId: deviceId);
    } catch (_) {
    } finally {
      connectedDeviceId.value = "";
    }
  }

  void _resetConnectNotifiersForNewSession() {
    _isConnectedNotifier.value = false;
    handshakeCompleteNotifier.value = false;
    bleFirmwareVersion.value = '';
  }

  void _resetHandshakeSessionState() {
    bleProcess.cancelRxTimeout();
    resetProtocolState();
    bleProcess.resetProcessState();
    bleProcess.clearSessionAccessCode();
    bleCurrentState = BleStates.REQ_ENCY_KEY;
    bleStateMachineState = BleStates.REQ_ENCY_KEY;
    bleAESKey.clear();
    currentOperationMode = BleOperationMode.none;
    isLogRetrievalDoneOnce = false;
    notifyChar = null;
    writeChar = null;

    if (_handshakeCompleter != null && !_handshakeCompleter!.isCompleted) {
      _handshakeCompleter!.completeError(
        Exception(StringConstants.bleSessionReset),
      );
      _handshakeCompleter = null;
    }
  }

  Future<void> _tearDownConnectionAttempt(
    String deviceId, {
    bool forceAbortNative = false,
  }) async {
    final hadGatt = _isGattConnected || _connectedOnce;

    await _notifySub?.cancel();
    await _connectionSub?.cancel();

    _notifySub = null;
    _connectionSub = null;
    _connectedOnce = false;
    _isGattConnected = false;
    _isConnectedNotifier.value = false;
    handshakeCompleteNotifier.value = false;
    bleFirmwareVersion.value = '';

    if (_handshakeCompleter != null && !_handshakeCompleter!.isCompleted) {
      _handshakeCompleter!.completeError(
        Exception(StringConstants.bleConnAbort),
      );
      _handshakeCompleter = null;
    }

    if (forceAbortNative || hadGatt) {
      try {
        await flutterReactiveBle.abortConnection(deviceId);
      } catch (_) {}
    }
  }

  Future<void> _abortActiveConnectSession() async {
    final deviceId =
        selectedDevice?.id ??
        (connectedDeviceId.value.isNotEmpty ? connectedDeviceId.value : null);
    if (deviceId != null && deviceId.isNotEmpty) {
      await _tearDownConnectionAttempt(deviceId, forceAbortNative: true);
    } else {
      await _notifySub?.cancel();
      await _connectionSub?.cancel();
      _notifySub = null;
      _connectionSub = null;
      _resetConnectNotifiersForNewSession();
    }
    selectedDevice = null;
    connectedBtDevice.value = null;
    connectedDeviceId.value = '';
  }

  Future<void> connectToKnownDevice({
    int maxRetries = 5,
    Duration retryDelay = const Duration(seconds: 1),
    Duration connectionTimeout = const Duration(seconds: 10),
    required DiscoveredDevice device,
    int? manufacturerDataOverride,
    bool skipConnectionHandshake = false,
  }) async {
    if (isConnected) {
      shutdown();
      return;
    }

    if (DemoBle.enabled) {
      _connectInProgress = true;
      try {
        selectedDevice = device;
        connectedDeviceId.value = device.id;
        receivedPanelName.value = device.name;
        _isConnectedNotifier.value = false;
        handshakeCompleteNotifier.value = false;
        maxBleConnectionRetriesReached.value = false;
        await Future.delayed(const Duration(milliseconds: 700));
        _isConnectedNotifier.value = true;
        handshakeCompleteNotifier.value = true;
      } finally {
        _connectInProgress = false;
      }
      return;
    }

    if (_connectInProgress) {
      await _abortActiveConnectSession();
    }

    _connectInProgress = true;
    maxBleConnectionRetriesReached.value = false;
    _resetConnectNotifiersForNewSession();
    _resetHandshakeSessionState();

    if (_lastDisconnectAt != null) {
      const minCooldown = Duration(milliseconds: 800);
      final elapsed = DateTime.now().difference(_lastDisconnectAt!);
      if (elapsed < minCooldown) {
        await Future.delayed(minCooldown - elapsed);
      }
    }

    int attempt = 0;

    try {
      while (attempt < maxRetries) {
        attempt++;

        try {
          selectedDevice = device;
          connectedBtDevice.value =
              device.device ?? fbp.BluetoothDevice.fromId(device.id);
          _connectedOnce = false;
          await _connectOnce(
            device,
            manufacturerDataOverride: manufacturerDataOverride,
            connectionTimeout: connectionTimeout,
            skipConnectionHandshake: skipConnectionHandshake,
          );
          Logger(StringConstants.bleConnSuccess);
          return;
        } catch (e) {
          Logger("BLE attempt $attempt failed: $e");

          await _tearDownConnectionAttempt(
            device.id,
            forceAbortNative: attempt >= maxRetries,
          );
          selectedDevice = null;
          connectedBtDevice.value = null;
          connectedDeviceId.value = '';

          if (attempt >= maxRetries) {
            processDesc.value = StringConstants.bleMaxRetryReached;
            maxBleConnectionRetriesReached.value = true;
            rethrow;
          }

          if (retryDelay > Duration.zero) {
            await Future.delayed(retryDelay);
          }
        }
      }
    } finally {
      _connectInProgress = false;
    }
  }

  Future<void> _refreshGattIfNeeded(String deviceId) async {
    if (!Platform.isAndroid) return;

    try {
      await flutterReactiveBle.clearGattCache(deviceId);
    } catch (_) {}
  }

  Future<void> _connectOnce(
    DiscoveredDevice device, {
    int? manufacturerDataOverride,
    Duration connectionTimeout = const Duration(seconds: 10),
    bool skipConnectionHandshake = false,
  }) async {
    await [
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.location,
    ].request();

    if (await Permission.bluetoothConnect.isDenied ||
        await Permission.location.isDenied) {
      throw Exception(StringConstants.blePermissionNotGranted);
    }

    final Completer<void> connectedCompleter = Completer();
    var ignoreInitialDisconnectedEmission = true;
    List<int> md = device.manufacturerData;

    if (manufacturerDataOverride != null) {
      md = [manufacturerDataOverride];
    } else if (md.isEmpty &&
        selectedDevice != null &&
        selectedDevice!.id == device.id) {
      md = selectedDevice!.manufacturerData;
    } else if (md.isEmpty) {}
    final statusByte = manufacturerDataOverride ?? BleMsdUtils.statusByte(md);

    _connectionSub = flutterReactiveBle
        .connectToDevice(id: device.id, connectionTimeout: connectionTimeout)
        .listen(
          (update) async {
            if (update.connectionState == DeviceConnectionState.connected) {
              bleManufacturerData.value = statusByte;
              _isConnectedNotifier.value = true;
              isBleDisconnected = false;
              connectedDeviceId.value = device.id;
              _isGattConnected = true;

              if (_connectedOnce) return;
              _connectedOnce = true;
              await Future.delayed(const Duration(milliseconds: 300));

              notifyChar = QualifiedCharacteristic(
                characteristicId: notifyUuid,
                serviceId: serviceUuid,
                deviceId: device.id,
              );

              writeChar = QualifiedCharacteristic(
                characteristicId: writeUuid,
                serviceId: serviceUuid,
                deviceId: device.id,
              );

              negotiatedAttMtu = await flutterReactiveBle.requestMtu(
                deviceId: device.id,
                mtu: 256,
              );

              print('negotiatedAttMtu: $negotiatedAttMtu');

              bleProcess.deviceConnectState =
                  DeviceConnectState.registerNotifyHandler;

              if (!connectedCompleter.isCompleted) {
                connectedCompleter.complete();
              }
            }

            if (update.connectionState == DeviceConnectionState.disconnected) {
              if (!_connectedOnce &&
                  !_isGattConnected &&
                  ignoreInitialDisconnectedEmission) {
                ignoreInitialDisconnectedEmission = false;
                return;
              }

              _resetHandshakeSessionState();

              _isConnectedNotifier.value = false;
              handshakeCompleteNotifier.value = false;
              bleFirmwareVersion.value = '';
              isBleDisconnected = true;
              _isGattConnected = false;
              _connectedOnce = false;

              bleProcess.clearSessionAccessCode();

              await _notifySub?.cancel();
              _notifySub = null;
              isLogRetrievalDoneOnce = false;

              if (_handshakeCompleter != null &&
                  !_handshakeCompleter!.isCompleted) {
                _handshakeCompleter!.completeError(
                  Exception(StringConstants.disconnectHandshake),
                );
                _handshakeCompleter = null;
              }

              if (!connectedCompleter.isCompleted) {
                connectedCompleter.completeError(
                  Exception(StringConstants.disconnectConn),
                );
              }
            }
          },
          onError: (e) {
            if (!connectedCompleter.isCompleted) {
              connectedCompleter.completeError(e);
            }
          },
        );

    await connectedCompleter.future;

    final isBootLoaderMode = statusByte == BleMsdUtils.statusBootloader;
    currentOperationMode = BleOperationMode.none;
    if (!skipConnectionHandshake && !isBootLoaderMode) {
      handshakeCompleteNotifier.value = false;
      _handshakeCompleter = Completer<void>();
      try {
        await registerNotifyHandler();
        await _handshakeCompleter!.future;
        handshakeCompleteNotifier.value = true;
      } finally {
        _handshakeCompleter = null;
      }
    } else {
      if (isBootLoaderMode && !skipConnectionHandshake) {
        await registerNotifyHandler(isChipInBootLoader: true);
      }
      handshakeCompleteNotifier.value = true;
    }
  }

  Future<void> registerNotifyHandler({
    bool? isChipInBootLoader = false,
    bool? isExtOut = false,
  }) async {
    if (isUsbLink) return;

    if (_notifySub != null) {
      try {
        await _notifySub?.cancel();
      } catch (_) {}
      _notifySub = null;
    }

    if (!isConnected) {
      return;
    }

    if (notifyChar == null) {
      return;
    }

    try {
      _notifySub = flutterReactiveBle
          .subscribeToCharacteristic(notifyChar!)
          .listen(
            (data) => notificationHandler(Uint8List.fromList(data)),
            onError: (e) {
              _notifySub = null;
            },
          );

      if (Platform.isWindows) {
        await flutterReactiveBle.waitForWindowsNotifySubscription();
      }
      await Future.delayed(const Duration(milliseconds: 300));

      if (isChipInBootLoader != true) {
        bleProcess.requestENCKey();
      } else {
        bleStateMachineState = BleStates.SEND_AUTHN_MSG;
        bleCurrentState = BleStates.SEND_AUTHN_MSG;
        bleProcess.sendAuthPacket();
      }
    } catch (e) {
      _notifySub = null;
      rethrow;
    }
  }

  /// Opens a CDC COM port and marks the session connected.
  ///
  /// No encryption-key or auth packet is sent. The first panel exchange is
  /// the access-code Techno Switch frame, written with no BLE wrapper.
  Future<void> connectUsb(UsbComPort port) async {
    if (!Platform.isWindows) {
      throw UnsupportedError('USB CDC is only available on Windows');
    }
    if (isConnected) {
      await disconnectConnectedDevice();
    }

    _resetHandshakeSessionState();
    _isConnectedNotifier.value = false;
    handshakeCompleteNotifier.value = false;
    await usbLink.open(port);
    await _listenForUsbFrames();

    final device = port.toDiscoveredDevice();
    selectedDevice = device;
    connectedDeviceId.value = device.id;
    receivedPanelId.value = '';
    receivedPanelName.value = device.name;
    negotiatedAttMtu = 512;
    _markUsbSessionReady(device.id);
  }

  Future<void> reconnectUsb(String portName) async {
    final port = UsbCdcLink.findByName(portName);
    if (port == null) {
      throw Exception('USB port $portName is not connected');
    }
    await connectUsb(port);
  }

  Future<void> _listenForUsbFrames() async {
    await _usbFrameSub?.cancel();
    _usbFrameSub = usbLink.frames.listen(
      (frame) {
        InputSetupPayloadDebug.logBleFrame('RECEIVE', 'usb', frame);
        final wrapped = _wrapTsAsBleFrame(frame);
        if (wrapped.isEmpty) return;
        notificationHandler(wrapped);
      },
      onError: (Object _) {
        if (_usbClosing || !isUsbLink) return;
        disconnectConnectedDevice();
      },
    );
  }

  void _markUsbSessionReady(String deviceId) {
    notifyChar = QualifiedCharacteristic(
      characteristicId: notifyUuid,
      serviceId: serviceUuid,
      deviceId: deviceId,
    );
    writeChar = QualifiedCharacteristic(
      characteristicId: writeUuid,
      serviceId: serviceUuid,
      deviceId: deviceId,
    );
    _notifySub ??= const Stream<List<int>>.empty().listen((_) {});
    bleCurrentState = BleStates.IDLE;
    bleStateMachineState = BleStates.IDLE;
    currentOperationMode = BleOperationMode.none;
    isBleDisconnected = false;
    _isConnectedNotifier.value = true;
    handshakeCompleteNotifier.value = true;
  }

  Uint8List _wrapTsAsBleFrame(Uint8List payload) {
    if (payload.isEmpty) return Uint8List(0);
    return Uint8List.fromList(
      bleFrameFormat(0x1000, 0x01, payload.length, payload),
    );
  }

  Future<void> disconnectConnectedDevice() async {
    receivedPanelName.value = "";
    receivedPanelId.value = "";
    if (bleProcess.liveEventPhase != LiveEventPhase.idle) {
      await bleProcess.stopLiveEvents();
    }
    if (usbLink.isOpen) {
      _usbClosing = true;
      try {
        await _usbFrameSub?.cancel();
        _usbFrameSub = null;
        await usbLink.close();
        if (isConnected) {
          await disconnectHandler(deviceId: connectedDeviceId.value);
        }
      } finally {
        _usbClosing = false;
      }
      return;
    }
    if (!isConnected) {
      return;
    }

    if (DemoBle.enabled) {
      await disconnectHandler(deviceId: connectedDeviceId.value);
      return;
    }

    fbp.BluetoothDevice? device = connectedBtDevice.value;

    if (device == null && selectedDevice != null) {
      device = fbp.BluetoothDevice.fromId(selectedDevice!.id);
    }

    try {
      if (device != null) {
        await device.disconnect();
      } else {
        return;
      }
    } catch (_) {
    } finally {
      final deviceId = device?.remoteId.str ?? connectedDeviceId.value;
      connectedBtDevice.value = null;
      await disconnectHandler(deviceId: deviceId);
    }
  }

  Future<void> disconnectHandler({String? deviceId}) async {
    await _notifySub?.cancel();
    await _connectionSub?.cancel();

    _notifySub = null;
    _connectionSub = null;

    if (deviceId != null && deviceId.isNotEmpty) {
      try {
        await flutterReactiveBle.abortConnection(deviceId);
      } catch (_) {}
    }

    _isGattConnected = false;
    _connectedOnce = false;
    selectedDevice = null;
    connectedBtDevice.value = null;
    _isConnectedNotifier.value = false;
    handshakeCompleteNotifier.value = false;
    bleFirmwareVersion.value = '';
    _resetHandshakeSessionState();
    _lastDisconnectAt = DateTime.now();
  }

  Future<void> shutdown({String? deviceId}) async {
    if (deviceId != null && deviceId.isNotEmpty) {
      await _refreshGattIfNeeded(deviceId);
    }

    await _scanSub?.cancel();
    await _notifySub?.cancel();
    await _connectionSub?.cancel();

    _resetHandshakeSessionState();

    _scanSub = null;
    _notifySub = null;
    _connectionSub = null;
    _isGattConnected = false;
    _connectedOnce = false;
    selectedDevice = null;
    isBleDisconnected = true;
    _isConnectedNotifier.value = false;
    handshakeCompleteNotifier.value = false;
    bleFirmwareVersion.value = '';
  }

  bool _hasEncryptionKey() {
    final dynamic key = bleAESKey[StringConstants.bleAeskey];
    return key is List<int> && key.length >= kBleEncryKeyByteSize;
  }

  bool _isBootloaderMode() {
    return bleManufacturerData.value == BleMsdUtils.statusBootloader;
  }

  bool _shouldEncryptOutgoing({required bool encryptParam}) {
    if (isUsbLink ||
        !encryptParam ||
        _isBootloaderMode() ||
        !_hasEncryptionKey()) {
      return false;
    }
    return BleCrypto.shouldTransform(
      encryptParam: true,
      pastEncryptionKeyExchange:
          handshakeCompleteNotifier.value ||
          bleCurrentState.index > BleStates.REQ_ENCY_KEY.index,
    );
  }

  Uint8List _transformOutgoingFrame(Uint8List frame, {bool encrypt = true}) {
    if (!_shouldEncryptOutgoing(encryptParam: encrypt)) {
      return frame;
    }
    final List<int> key = bleAESKey[StringConstants.bleAeskey] as List<int>;
    return BleCrypto.transformTx(frame, key);
  }

  bool _shouldDecryptIncomingFrame() {
    if (_isBootloaderMode()) {
      return false;
    }
    return BleCrypto.shouldTransform(
          encryptParam: true,
          pastEncryptionKeyExchange:
              handshakeCompleteNotifier.value ||
              bleCurrentState.index > BleStates.REQ_ENCY_KEY.index,
        ) &&
        _hasEncryptionKey();
  }

  bool _isFirmwareTransferState(BleStates state) {
    return state == BleStates.SEND_JUMP_FIRMWARE_PACKET ||
        state == BleStates.SEND_START_FIRMWARE_PACKET ||
        state == BleStates.SEND_FIRMWARE_PACKET ||
        state == BleStates.SEND_END_FIRMWARE_PACKET;
  }

  Uint8List _decryptIncomingFrame(Uint8List data) {
    final List<int> key = bleAESKey[StringConstants.bleAeskey] as List<int>;
    return BleCrypto.transformRx(data, key);
  }

  Future<void> notificationHandler(Uint8List data) async {
    if ((bleProcess.isOtaCompleted ||
            otaProcessState == OtaProcessState.notInUse) &&
        isBleDisconnected) {
      return;
    }

    txData = 1;
    bleProcess.cancelRxTimeout();
    _pollInFlight = false;

    if (isUsbLink) {
      receivedPollCount++;
      bleRxFrame = bleParseAndUpdateRxFrame(data, data.length);
      if (bleValidateRxFrame(bleRxFrame)) {
        await bleProcess.bleRxFrameProcess(bleRxFrame);
      }
      return;
    }

    if (_shouldDecryptIncomingFrame()) {
      // InputSetupPayloadDebug.logBleFrame(
      //   'RECEIVE',
      //   'ble-frame-encrypted',
      //   data,
      // );
      data = _decryptIncomingFrame(data);
    }

    if (_isFirmwareTransferState(bleCurrentState)) {
      // OTA TX is driven from firmware_upgrade_bottom_sheet; ignore RX here.
      return;
    }

    if (bleCurrentState == BleStates.REQ_ENCY_KEY) {
      bleRxFrame = bleParseAndUpdateRxFrame(data, data.length);
      if (bleValidateRxFrame(bleRxFrame)) {
        final List<int> payload = bleRxFrame.payload;
        bleAESKey[StringConstants
            .bleAeskey] = BleCrypto.extractKeyFromHandshakePayload(payload);

        if (payload.length >= 10) {
          final firmwareVersionBytes = payload.sublist(
            payload.length - 28,
            payload.length - 18,
          );
          final hardwareVersionBytes = payload.sublist(
            payload.length - 18,
            payload.length - 11,
          );
          final hardwareVersion = String.fromCharCodes(hardwareVersionBytes);
          final bleVersion = String.fromCharCodes(firmwareVersionBytes);
          bleFirmwareVersion.value = bleVersion;
          bleHardwareVersion.value = hardwareVersion;
        } else {
          bleFirmwareVersion.value = '';
        }

        await Future.delayed(Duration(milliseconds: 300));
        bleStateMachineState = BleStates.SEND_AUTHN_MSG;
        bleCurrentState = BleStates.SEND_AUTHN_MSG;

        bleProcess.sendAuthPacket();
      }
    } else if (bleCurrentState == BleStates.SEND_AUTHN_MSG) {
      bleRxFrame = bleParseAndUpdateRxFrame(data, data.length);

      if (bleValidateRxFrame(bleRxFrame)) {
        await Future.delayed(Duration(seconds: 1));

        if (currentOperationMode == BleOperationMode.none) {
          bleCurrentState = BleStates.IDLE;
          bleStateMachineState = BleStates.IDLE;
          if (_handshakeCompleter != null &&
              !_handshakeCompleter!.isCompleted) {
            _handshakeCompleter!.complete();
          }
        } else if (currentOperationMode == BleOperationMode.firmwareUpgrade) {
          bleCurrentState = BleStates.SEND_START_FIRMWARE_PACKET;
          bleStateMachineState = BleStates.SEND_START_FIRMWARE_PACKET;
        } else if (currentOperationMode == BleOperationMode.logRetrieval) {
          bleCurrentState = BleStates.PROCESS_PANEL_EVT_LOG_READ;
          bleStateMachineState = BleStates.PROCESS_PANEL_EVT_LOG_READ;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.extOutFetch) {
          bleCurrentState = BleStates.SEND_EXT_OUT_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState = BleStates.SEND_EXT_OUT_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.extOutApply) {
          bleCurrentState = BleStates.SEND_EXT_OUT_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState = BleStates.SEND_EXT_OUT_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.inputSetupFetch) {
          bleCurrentState = BleStates.SEND_INPUT_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState = BleStates.SEND_INPUT_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.inputSetupApply) {
          bleCurrentState = BleStates.SEND_INPUT_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState = BleStates.SEND_INPUT_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.relaySetupFetch) {
          bleCurrentState = BleStates.SEND_RELAY_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState = BleStates.SEND_RELAY_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.relaySetupApply) {
          bleCurrentState = BleStates.SEND_RELAY_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState = BleStates.SEND_RELAY_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.zoneSetupFetch) {
          bleCurrentState = BleStates.SEND_ZONE_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState = BleStates.SEND_ZONE_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.zoneSetupApply) {
          bleCurrentState = BleStates.SEND_ZONE_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState = BleStates.SEND_ZONE_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.radioSetupFetch) {
          bleCurrentState = BleStates.SEND_RADIO_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState = BleStates.SEND_RADIO_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.radioSetupApply) {
          bleCurrentState = BleStates.SEND_RADIO_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState = BleStates.SEND_RADIO_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.moduleSetupFetch) {
          bleCurrentState = BleStates.SEND_MODULE_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState = BleStates.SEND_MODULE_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.lBusSetupFetch) {
          bleCurrentState = BleStates.SEND_L_BUS_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState = BleStates.SEND_L_BUS_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.lBusSetupApply) {
          bleCurrentState = BleStates.SEND_L_BUS_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState = BleStates.SEND_L_BUS_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.sounderSetupFetch) {
          bleCurrentState = BleStates.SEND_SOUNDER_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState = BleStates.SEND_SOUNDER_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.sounderSetupApply) {
          bleCurrentState = BleStates.SEND_SOUNDER_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState = BleStates.SEND_SOUNDER_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode ==
            BleOperationMode.panelDateTimeApply) {
          bleCurrentState = BleStates.SEND_PANEL_DATE_TIME_CMD_APPLY_PACKET;
          bleStateMachineState =
              BleStates.SEND_PANEL_DATE_TIME_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.systemConfigFetch ||
            currentOperationMode == BleOperationMode.systemConfigApply) {
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 15),
          );
        } else if (currentOperationMode == BleOperationMode.serviceDueFetch) {
          bleCurrentState = BleStates.SEND_SERVICE_DUE_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState =
              BleStates.SEND_SERVICE_DUE_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.serviceDueApply) {
          bleCurrentState = BleStates.SEND_SERVICE_DUE_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState =
              BleStates.SEND_SERVICE_DUE_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode ==
            BleOperationMode.accessCodeSetupFetch) {
          bleCurrentState = BleStates.SEND_ACCESS_CODE_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState =
              BleStates.SEND_ACCESS_CODE_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode ==
            BleOperationMode.accessCodeSetupApply) {
          bleCurrentState = BleStates.SEND_ACCESS_CODE_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState =
              BleStates.SEND_ACCESS_CODE_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode ==
            BleOperationMode.panelInfoSetupFetch) {
          bleCurrentState = BleStates.SEND_PANEL_INFO_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState =
              BleStates.SEND_PANEL_INFO_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode ==
            BleOperationMode.panelInfoSetupApply) {
          bleCurrentState = BleStates.SEND_PANEL_INFO_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState =
              BleStates.SEND_PANEL_INFO_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode ==
            BleOperationMode.generalModuleSetupFetch) {
          bleCurrentState =
              BleStates.SEND_GENERAL_MODULE_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState =
              BleStates.SEND_GENERAL_MODULE_SETUP_CMD_FETCH_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode ==
            BleOperationMode.generalModuleSetupApply) {
          bleCurrentState =
              BleStates.SEND_GENERAL_MODULE_SETUP_CMD_APPLY_PACKET;
          bleStateMachineState =
              BleStates.SEND_GENERAL_MODULE_SETUP_CMD_APPLY_PACKET;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode ==
            BleOperationMode.liveEventsRetrieval) {
          bleCurrentState = BleStates.PROCESS_PANEL_LIVE_EVENTS_READ;
          bleStateMachineState = BleStates.PROCESS_PANEL_LIVE_EVENTS_READ;
          bleProcess.startOtherPacketsRxTimeout(
            timeout: const Duration(seconds: 5),
          );
          Get.find<BleLogController>().sendNetworkPacket();
        } else if (currentOperationMode == BleOperationMode.adcSetupFetch) {
          bleCurrentState = BleStates.SEND_ADC_SETUP_CMD_FETCH_PACKET;
          bleStateMachineState = BleStates.SEND_ADC_SETUP_CMD_FETCH_PACKET;
          otaProcessState = OtaProcessState.sendAdcSetupFetchCmdPkt;
          bleProcess.isNetworkPacketProcess.value = false;
          bleProcess.checkForAdcSetupFetchRes = 1;
          bleProcess.processDesc.value = StringConstants.downloadingAdcSetup;
          bleProcess.startRxTimeout();
          await sendDiagnosticsSetupFetchCmdPkt();
        }
      }
    } else {
      receivedPollCount++;
      bleParseAndUpdateRxFrame(data, data.length);

      if (bleValidateRxFrame(bleRxFrame)) {
        await bleProcess.bleRxFrameProcess(bleRxFrame);
      }
    }
  }

  void registerNotificationListener(characteristic) {
    characteristic.value.listen((data) async {
      await notificationHandler(data);
    });
  }

  OtaProcessState otaProcessState = OtaProcessState.sendNetworkPacket;

  int toolsFletcherChecksum(List<int> buffer) {
    return TsFrame.fletcherChecksum(buffer);
  }

  List<int> convertToBytes(dynamic data) {
    if (data is List<int>) return data;
    if (data is String) return data.codeUnits;
    throw Exception(StringConstants.invalidDataByteConv);
  }

  static crcCcittFalse(
    List<int> data, {
    int poly = 0x1021,
    int initVal = BleConstants.baseFF,
  }) {
    int crc = initVal;

    for (int byte in data) {
      crc ^= (byte << 8) & BleConstants.baseFF;
      for (int i = 0; i < 8; i++) {
        if ((crc & 0x8000) != 0) {
          crc = ((crc << 1) ^ poly) & BleConstants.baseFF;
        } else {
          crc = (crc << 1) & BleConstants.baseFF;
        }
      }
    }
    return crc & BleConstants.baseFF;
  }

  List<int> bleFrameFormat(
    int cmd,
    int typeOfFrame,
    int dataLen,
    List<int> data,
  ) {
    if (cmd <= 0 || typeOfFrame <= 0 || dataLen <= 0 || data.isEmpty) {
      return [];
    }

    List<int> frameBuff = List.filled(dataLen + BLE_FRAME_FILED_SIZE, 0);

    frameBuff[enBLE_SOF_MSB_POS] = enBLE_SOF_MSB;
    frameBuff[enBLE_SOF_LSB_POS] = enBLE_SOF_LSB;
    frameBuff[enBLE_CMD_MSB_POS] = (cmd >> 8) & BleConstants.base;
    frameBuff[enBLE_CMD_LSB_POS] = cmd & BleConstants.base;
    frameBuff[enBLE_TOF_POS] = typeOfFrame;
    frameBuff[enBLE_DATA_LEN_MSB_POS] = (dataLen >> 8) & BleConstants.base;
    frameBuff[enBLE_DATA_LEN_LSB_POS] = dataLen & BleConstants.base;

    for (int i = 0; i < dataLen; i++) {
      frameBuff[enBLE_DATA_POS + i] = data[i];
    }

    int crc = crcCcittFalse(frameBuff.sublist(0, enBLE_DATA_POS + dataLen));

    frameBuff[enBLE_DATA_POS + dataLen] = (crc >> 8) & BleConstants.base;
    frameBuff[enBLE_DATA_POS + 1 + dataLen] = crc & BleConstants.base;
    frameBuff[enBLE_DATA_POS + 2 + dataLen] = enBLE_EOF_MSB;
    frameBuff[enBLE_DATA_POS + 3 + dataLen] = enBLE_EOF_LSB;

    return frameBuff;
  }

  Future<void> sendData(
    Uint8List frame, {
    bool encrypt = true,
    bool withoutResponse = false,
  }) async {
    if (isUsbLink) return;
    if (!isConnected || writeChar == null) return;

    try {
      final Uint8List dataToSend = _transformOutgoingFrame(
        frame,
        encrypt: encrypt,
      );

      if (withoutResponse) {
        await flutterReactiveBle.writeCharacteristicWithoutResponse(
          writeChar!,
          value: dataToSend,
        );
      } else {
        await flutterReactiveBle.writeCharacteristicWithResponse(
          writeChar!,
          value: dataToSend,
        );
      }
    } catch (e) {
      Logger("Sending data failed with error: $e");
      final handshake = _handshakeCompleter;
      if (handshake != null && !handshake.isCompleted) {
        handshake.completeError(e);
      }
    }
  }

  Future<void> sendSmallDataFrame(
    int cmd,
    int length,
    List<int> data, {
    bool encrypt = true,
  }) async {
    if (isUsbLink) {
      usbLink.write(Uint8List.fromList(data));
      return;
    }
    if (writeChar == null) return;

    List<int> frame = bleFrameFormat(cmd, 0x01, length, data);
    Uint8List frameBytes = aes.convertToBytes(frame);

    await sendData(frameBytes, encrypt: encrypt);
  }

  Future<void> sendAesKeyReq() async {
    List<int> reqFrame = bleFrameFormat(0x1000, 0x01, 1, [0x00]);

    Uint8List reqFrameBytes = aes.convertToBytes(reqFrame);

    await sendData(reqFrameBytes, encrypt: false);
  }

  Future<void> sendAuthnMsg() async {
    if (writeChar == null) return;

    List<int> msgBytes = BLE_AUTHN_MSG.codeUnits;

    List<int> authnMsgFrame = bleFrameFormat(
      0x1000,
      0x02,
      msgBytes.length,
      msgBytes,
    );

    Uint8List frameBytes = Uint8List.fromList(authnMsgFrame);

    await sendData(frameBytes);
  }

  Future<void> sendNetworkPacket() async {
    bleProcess.isNetworkPacketProcess.value = true;
    u8TxPktCnt = 0;

    List<int> u8Pkt = List.filled(216, 0);
    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.net;
    u8Pkt[4] = BleConstants.txPkNoInit;
    u8Pkt[5] = BleConstants.rxPkNoInit;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.moduleId;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    if (currentOperationMode == BleOperationMode.inputSetupFetch ||
        currentOperationMode == BleOperationMode.inputSetupApply ||
        bleProcess.isSessionAccessCodeValidationOnly) {
      InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'network', u8Pkt);
    }

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendModuleIdPacket() async {
    bleProcess.isNetworkPacketProcess.value = true;
    u8TxPktCnt = 0;

    final header = Uint8List(TsFrame.headerLength);
    header[0] = BleConstants.sot;
    header[1] = BleConstants.des;
    header[2] = BleConstants.ori;
    header[3] = BleConstants.type.nrm;
    header[4] = BleConstants.txPkNoInit;
    header[5] = BleConstants.rxPkNoInit;
    header[6] = BleConstants.network.modules;
    header[11] = BleConstants.socket.radio;
    header[12] = BleConstants.command.moduleId;

    final u8Pkt = TsFrame.build(header, const <int>[]);

    InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'module-id', u8Pkt);

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendPollPacket() async {
    if (bleProcess.isOtaCompleted &&
        otaProcessState == OtaProcessState.notInUse) {
      return;
    }

    if (_pollInFlight) {
      return;
    }
    _pollInFlight = true;

    List<int> pollPkt = List.filled(216, 0);
    pollPkt[0] = BleConstants.sot;
    pollPkt[1] = BleConstants.des;
    pollPkt[2] = BleConstants.ori;
    pollPkt[3] = BleConstants.type.poll;
    pollPkt[4] = (u8TxPktCnt + 1) & BleConstants.base;
    pollPkt[5] = (u8RxPktCnt & BleConstants.base);
    pollPkt[6] = BleConstants.network.radio;
    pollPkt[11] = BleConstants.socket.radio;

    int checksum = toolsFletcherChecksum(pollPkt.sublist(0, 216 - 3));

    pollPkt[213] = (checksum >> 8) & BleConstants.base;
    pollPkt[214] = checksum & BleConstants.base;
    pollPkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, pollPkt);
  }

  void resetPollInFlight() {
    _pollInFlight = false;
  }

  Future<void> sendAccessKeyPkt() async {
    u8TxPktCnt += 1;

    final String accessKeyString = accessKey.value;
    print("Access Key String: $accessKeyString");
    final List<int> accessKeyBytes = accessKeyString.codeUnits;
    accessKeyLength.value = accessKeyBytes.length;

    print('Access Key Length: ${accessKeyLength.value}');

    if (bleProcess.isSessionAccessCodeValidationOnly) {
      final header = Uint8List(TsFrame.headerLength);
      header[0] = BleConstants.sot;
      header[1] = BleConstants.des;
      header[2] = BleConstants.ori;
      header[3] = BleConstants.type.nrm;
      header[4] = u8TxPktCnt & BleConstants.base;
      header[5] = u8RxPktCnt & BleConstants.base;
      header[6] = BleConstants.network.radio;
      header[10] = BleConstants.mode.instruction.ctrl;
      header[11] = BleConstants.socket.radio;
      header[12] = BleConstants.command.ctrlAcces;

      final body = Uint8List(1 + accessKeyBytes.length);
      body[0] = accessKeyLength.value & BleConstants.base;
      body.setRange(1, body.length, accessKeyBytes);

      final pkt = TsFrame.build(header, body);
      InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'access-key', pkt);
      await sendSmallDataFrame(0x1000, pkt.length, pkt);
      if (isUsbLink && usbAccessKeyNeedsSecondWrite) {
        await Future<void>.delayed(const Duration(milliseconds: 150));
        if (bleProcess.isSessionAccessCodeValidationOnly &&
            otaProcessState == OtaProcessState.sendAccessKeyPacket) {
          InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'access-key', pkt);
          await sendSmallDataFrame(0x1000, pkt.length, pkt);
        }
      }
      return;
    }

    final List<int> pkt = List.filled(216, 0);

    for (int i = 0; i < accessKeyLength.value; i++) {
      pkt[14 + i] = accessKeyBytes[i];
    }

    pkt[0] = BleConstants.sot;
    pkt[1] = BleConstants.des;
    pkt[2] = BleConstants.ori;
    pkt[3] = BleConstants.type.nrm;
    pkt[4] = u8TxPktCnt & BleConstants.base;
    pkt[5] = u8RxPktCnt & BleConstants.base;
    pkt[6] = BleConstants.network.radio;
    pkt[10] = BleConstants.mode.instruction.ctrl;
    pkt[11] = BleConstants.socket.radio;
    pkt[12] = BleConstants.command.ctrlAcces;
    pkt[13] = accessKeyLength.value & BleConstants.base;

    final int checksum = toolsFletcherChecksum(pkt.sublist(0, 216 - 3));

    pkt[213] = (checksum >> 8) & BleConstants.base;
    pkt[214] = checksum & BleConstants.base;
    pkt[215] = BleConstants.eot;

    InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'access-key', pkt);

    await sendSmallDataFrame(0x1000, 216, pkt);
  }

  Future<void> sendStartCntrlCmdPkt() async {
    u8TxPktCnt += 1;

    Uint8List u8Pkt = Uint8List(216);
    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.ctrl;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.ctrlResEventReport;
    u8Pkt[13] = BleConstants.ctrlResEvtReport.evtBufferMask.radioEvtPrinter;
    u8Pkt[14] = BleConstants.ctrlResEvtReport.evtBufferMode.start;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = 0xFD;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendStopCntrlCmdPkt() async {
    u8TxPktCnt += 1;

    Uint8List u8Pkt = Uint8List(216);
    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.ctrl;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.ctrlResEventReport;
    u8Pkt[13] = BleConstants.ctrlResEvtReport.evtBufferMask.radioEvtPrinter;
    u8Pkt[14] = BleConstants.ctrlResEvtReport.evtBufferMode.stop;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> newEventLogStartCmd({int kind = 2}) async {
    u8TxPktCnt += 1;

    final header = Uint8List(TsFrame.headerLength);
    header[0] = BleConstants.sot;
    header[1] = BleConstants.des;
    header[2] = BleConstants.ori;
    header[3] = BleConstants.type.nrm;
    header[4] = u8TxPktCnt & BleConstants.base;
    header[5] = u8RxPktCnt & BleConstants.base;
    header[6] = BleConstants.network.radio;
    header[10] = BleConstants.modeForBulkTransfer(kind);
    header[11] = BleConstants.socket.radio;
    header[12] = BleConstants.command.newEventLogStart;

    final pkt = TsFrame.build(header, <int>[kind & BleConstants.base]);
    final String name =
        kind == BleConstants.command.transferFirmwareUpgrade
            ? 'firmware-upgrade-start'
            : kind == BleConstants.command.transferSystemConfigDownload
            ? 'system-config-download-start'
            : kind == BleConstants.command.transferSystemConfigUpload
            ? 'system-config-upload-start'
            : 'event-log-start';
    InputSetupPayloadDebug.logBleFrame('TRANSMIT', name, pkt);
    await sendSmallDataFrame(0x1000, pkt.length, pkt);
  }

  Future<void> newEventLogFetchCmd({
    required int sequence,
    required int logCount,
    List<int> payload = const <int>[],
    String label = 'event-log-fetch',
    int kind = 2,
  }) async {
    u8TxPktCnt += 1;

    final header = Uint8List(TsFrame.headerLength);
    header[0] = BleConstants.sot;
    header[1] = BleConstants.des;
    header[2] = BleConstants.ori;
    header[3] = BleConstants.type.nrm;
    header[4] = u8TxPktCnt & BleConstants.base;
    header[5] = u8RxPktCnt & BleConstants.base;
    header[6] = BleConstants.network.radio;
    header[10] = BleConstants.modeForBulkTransfer(kind);
    header[11] = BleConstants.socket.radio;
    header[12] = BleConstants.command.newEventLogFetch;

    final Uint8List commandData = Uint8List(4 + payload.length);
    _writeUint16Le(commandData, 0, sequence);
    _writeUint16Le(commandData, 2, logCount);
    if (payload.isNotEmpty) {
      commandData.setRange(4, commandData.length, payload);
    }

    final pkt = TsFrame.build(header, commandData);
    InputSetupPayloadDebug.logBleFrame(
      'TRANSMIT',
      '$label seq=$sequence count=$logCount',
      pkt,
    );
    await sendSmallDataFrame(0x1000, pkt.length, pkt);
  }

  void _writeUint16Le(Uint8List target, int offset, int value) {
    target[offset] = value & BleConstants.base;
    target[offset + 1] = (value >> 8) & BleConstants.base;
  }

  Future<void> sendLiveEventBoundaryCmd(int action) async {
    final bool start = action == BleConstants.command.liveEventActionStart;
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbStatus,
      command: BleConstants.command.liveEvent,
      body: <int>[action & BleConstants.base],
      logName: start ? 'live-event-start' : 'live-event-end',
    );
  }

  Future<void> newEventLogEndCmd(
    int receivedCount, {
    String? logLabel,
    int kind = 2,
  }) async {
    u8TxPktCnt += 1;

    final header = Uint8List(TsFrame.headerLength);
    header[0] = BleConstants.sot;
    header[1] = BleConstants.des;
    header[2] = BleConstants.ori;
    header[3] = BleConstants.type.nrm;
    header[4] = u8TxPktCnt & BleConstants.base;
    header[5] = u8RxPktCnt & BleConstants.base;
    header[6] = BleConstants.network.radio;
    header[10] = BleConstants.modeForBulkTransfer(kind);
    header[11] = BleConstants.socket.radio;
    header[12] = BleConstants.command.newEventLogEnd;

    const int fieldBytes = 2;
    final Uint8List commandData = Uint8List(fieldBytes);
    _writeUint16Le(commandData, 0, receivedCount);

    final pkt = TsFrame.build(header, commandData);
    InputSetupPayloadDebug.logBleFrame(
      'TRANSMIT',
      logLabel ?? 'event-log-end logs=$receivedCount',
      pkt,
    );
    await sendSmallDataFrame(0x1000, pkt.length, pkt);
  }

  Future<void> sendJumpFirmwarePacket({bool withoutResponse = true}) async {
    if (!isConnected || writeChar == null) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    final Uint8List jumpFrame = aes.convertToBytes(
      bleFrameFormat(
        BleConstants.command.bleJump,
        BleConstants.firmware.firmwareType,
        BleConstants.firmware.firmwarelen,
        [BleConstants.firmware.firmwareData],
      ),
    );
    final Uint8List dataToSend = _transformOutgoingFrame(
      jumpFrame,
      encrypt: true,
    );
    try {
      if (withoutResponse) {
        await flutterReactiveBle.writeCharacteristicWithoutResponse(
          writeChar!,
          value: dataToSend,
        );
      } else {
        await flutterReactiveBle.writeCharacteristicWithResponse(
          writeChar!,
          value: dataToSend,
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> registerNotifyHandlerForFirmwareUpgrade({
    bool isChipInBootLoader = false,
  }) async {
    currentOperationMode = BleOperationMode.firmwareUpgrade;
    await registerNotifyHandler(isChipInBootLoader: isChipInBootLoader);
  }

  Future<void> sendStartFirmwarePacket() async {
    if (!isConnected || writeChar == null) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    List<int> startFrame = bleFrameFormat(
      BleConstants.command.startFirmware,
      BleConstants.firmware.firmwareType,
      BleConstants.firmware.firmwarelen,
      [BleConstants.firmware.firmwareData],
    );
    try {
      await flutterReactiveBle.writeCharacteristicWithResponse(
        writeChar!,
        value: startFrame,
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<void> sendEndFirmwarePacket() async {
    if (!isConnected || writeChar == null) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    List<int> endFrame = bleFrameFormat(
      BleConstants.command.endFirmware,
      BleConstants.firmware.firmwareType,
      BleConstants.firmware.firmwarelen,
      [BleConstants.firmware.firmwareData],
    );
    try {
      await flutterReactiveBle.writeCharacteristicWithResponse(
        writeChar!,
        value: endFrame,
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<void> sendFirmwarePacket(
    Uint8List packet, {
    bool? isFirstPacketAfterSkip = false,
  }) async {
    if (!isConnected || writeChar == null) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    List<int> firmwareFrame = bleFrameFormat(
      isFirstPacketAfterSkip == true
          ? BleConstants.command.sendFirstFirmwarePktAfterSkip
          : BleConstants.command.sendFirmware,
      BleConstants.firmware.firmwareType,
      packet.toList().length,
      packet.toList(),
    );

    try {
      await flutterReactiveBle.writeCharacteristicWithResponse(
        writeChar!,
        value: firmwareFrame,
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<void> sendFirmwarePackets(
    List<Uint8List> packets, {
    Duration interPacketDelay = const Duration(milliseconds: 20),
    void Function(int sent, int total)? onProgress,
  }) async {
    if (!isConnected || writeChar == null) {
      throw Exception(StringConstants.deviceNotConnected);
    }

    for (int i = 0; i < packets.length; i++) {
      await sendFirmwarePacket(packets[i]);
      onProgress?.call(i + 1, packets.length);
      if (i + 1 < packets.length) {
        await Future.delayed(interPacketDelay);
      }
    }
  }

  Future<void> sendExtOutSetupFetchCmdPkt() async {
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbSetup,
      command: BleConstants.command.extOutStatus,
      body: const <int>[BleConstants.extZoneNo],
      logName: 'ext-out-fetch',
    );
  }

  /// Builds the SETUP_EXT_OUT apply packet. When [previewOnly] is true, the TX
  /// counter is not incremented (for offline UI debugging).
  Uint8List buildExtOutSetupApplyPacket({bool previewOnly = false}) {
    final extOutConfig = ExtOutSetupPayload.fromBleProcess(bleProcess);
    return _buildTsSetup(
      mode: BleConstants.mode.instruction.dbSetup,
      command: BleConstants.command.extOutSetup,
      body: extOutConfig.toBytes(),
      advanceTx: !previewOnly,
    );
  }

  Future<void> sendExtOutSetupApplyCmdPkt() async {
    final u8Pkt = buildExtOutSetupApplyPacket();

    ExtOutSetupPayloadDebug.printFrame(
      u8Pkt,
      label: 'SETUP_EXT_OUT APPLY (TX)',
    );
    InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'ext-out-apply', u8Pkt);

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendFetchDipSettingPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.dipSetting;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendInputSetupFetchCmdPkt() async {
    u8TxPktCnt += 1;

    final u8Pkt = TsFrame.build(
      _tsHeader(
        txCount: u8TxPktCnt,
        mode: BleConstants.mode.request.dbSetup,
        command: BleConstants.command.inputStatus,
      ),
      const <int>[],
    );

    InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'input-setup-fetch', u8Pkt);

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  /// Builds the SETUP_INPUT apply packet. When [previewOnly] is true, the TX
  /// counter is not incremented (for offline UI debugging).
  Uint8List buildInputSetupApplyPacket({bool previewOnly = false}) {
    if (!previewOnly) {
      u8TxPktCnt += 1;
    }

    final txCount = previewOnly ? (u8TxPktCnt + 1) : u8TxPktCnt;
    final inputConfig = InputSetupPayload.fromBleProcess(bleProcess);

    return TsFrame.build(
      _tsHeader(
        txCount: txCount,
        mode: BleConstants.mode.instruction.dbSetup,
        command: BleConstants.command.inputSetup,
      ),
      inputConfig.toBytes(),
    );
  }

  Uint8List _tsHeader({
    required int txCount,
    required int mode,
    required int command,
  }) {
    final header = Uint8List(TsFrame.headerLength);
    header[0] = BleConstants.sot;
    header[1] = BleConstants.des;
    header[2] = BleConstants.ori;
    header[3] = BleConstants.type.nrm;
    header[4] = txCount & BleConstants.base;
    header[5] = u8RxPktCnt & BleConstants.base;
    header[6] = BleConstants.network.radio;
    header[10] = mode;
    header[11] = BleConstants.socket.radio;
    header[12] = command;
    return header;
  }

  Uint8List _buildTsSetup({
    required int mode,
    required int command,
    List<int> body = const <int>[],
    bool advanceTx = true,
  }) {
    final int txCount;
    if (advanceTx) {
      u8TxPktCnt += 1;
      txCount = u8TxPktCnt;
    } else {
      txCount = u8TxPktCnt + 1;
    }
    return TsFrame.build(
      _tsHeader(txCount: txCount, mode: mode, command: command),
      body,
    );
  }

  /// Command `0x0F`, instruction control mode (`0x83`), payload `[1]`.
  /// The panel sends a response for this command. [previewOnly] builds the
  /// frame without advancing the TX counter.
  Uint8List buildFirmwareUpgradeCompletePacket({bool previewOnly = false}) {
    return _buildTsSetup(
      mode: BleConstants.mode.instruction.ctrl,
      command: BleConstants.command.firmwareUpgradeComplete,
      body: const <int>[1],
      advanceTx: !previewOnly,
    );
  }

  Future<void> _sendTsSetup({
    required int mode,
    required int command,
    List<int> body = const <int>[],
    required String logName,
  }) async {
    final pkt = _buildTsSetup(mode: mode, command: command, body: body);
    InputSetupPayloadDebug.logBleFrame('TRANSMIT', logName, pkt);
    await sendSmallDataFrame(0x1000, pkt.length, pkt);
  }

  Future<void> sendEngineeringTestPkt(int testCategory, {int target = 0}) async {
    final int index = target & BleConstants.base;
    await _sendTsSetup(
      mode: BleConstants.mode.instruction.ctrl,
      command: BleConstants.command.engineeringMode,
      body: <int>[
        BleConstants.engineeringMajor.testMode,
        testCategory & BleConstants.base,
        index,
      ],
      logName: BleConstants.engineeringTest.logName(testCategory, target: index),
    );
  }

  /// Engineering-mode command whose payload is `[major, 0, 0]`.
  Future<void> sendEngineeringMajorPkt(int major) async {
    final int category = major & BleConstants.base;
    await _sendTsSetup(
      mode: BleConstants.mode.instruction.ctrl,
      command: BleConstants.command.engineeringMode,
      body: <int>[category, 0x00, 0x00],
      logName: BleConstants.engineeringMajor.logName(category),
    );
  }

  Future<void> sendInputSetupApplyCmdPkt() async {
    final u8Pkt = buildInputSetupApplyPacket();

    InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'input-setup-apply', u8Pkt);

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendSounderSetupFetchCmdPkt() async {
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbSetup,
      command: BleConstants.command.newStructSounderCommand,
      logName: 'sounder-setup-fetch',
    );
  }

  /// Builds one SETUP_SOUNDER apply packet with sounders 1–3 at [13].
  /// When [previewOnly] is true, the TX counter is not incremented.
  Uint8List buildSounderSetupApplyPacket({bool previewOnly = false}) {
    final packet = _buildTsSetup(
      mode: BleConstants.mode.instruction.dbSetup,
      command: BleConstants.command.newStructSounderCommand,
      body: SounderSetupPayload.packedBytes(bleProcess),
      advanceTx: !previewOnly,
    );
    SounderSetupPayloadDebug.printStructs(packet, label: 'SETUP_SOUNDER APPLY');
    return packet;
  }

  Future<void> sendSounderSetupApplyCmdPkt() async {
    final u8Pkt = buildSounderSetupApplyPacket();

    SounderSetupPayloadDebug.printFrame(
      u8Pkt,
      label: 'SETUP_SOUNDER APPLY (TX)',
    );
    InputSetupPayloadDebug.logBleFrame(
      'TRANSMIT',
      'sounder-setup-apply',
      u8Pkt,
    );

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendPanelDateTimeApplyCmdPkt() async {
    await _sendTsSetup(
      mode: BleConstants.mode.instruction.dbSetup,
      command: BleConstants.command.panelDateTime,
      body: PanelDateTimePayload.toBytes(
        hour: panelDateTimeHour.value,
        minute: panelDateTimeMinute.value,
        second: panelDateTimeSecond.value,
        day: panelDateTimeDay.value,
        month: panelDateTimeMonth.value,
        year: panelDateTimeYear.value,
      ),
      logName: 'panel-date-time-apply',
    );
  }

  Future<void> sendSystemConfigInfoRequest() async {
    final u8Pkt = buildSystemConfigInfoFrame();
    SystemConfigPayloadDebug.printFrame(u8Pkt, 'system-config-info');
    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendSystemConfigPullChunk() async {
    final size = SystemConfigPayload.pullChunkSizeFor(
      bleProcess.systemConfigTotalSize,
      bleProcess.systemConfigSequence,
      chunkBytes: bleProcess.systemConfigChunkBytes,
    );
    bleProcess.systemConfigExpectedChunkSize = size;
    final u8Pkt = buildSystemConfigPullFrame(
      sequence: bleProcess.systemConfigSequence,
      size: size,
    );
    SystemConfigPayloadDebug.printFrame(
      u8Pkt,
      'system-config-pull-${bleProcess.systemConfigSequence}',
    );
    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendSystemConfigPushChunk(int sequence) async {
    final chunk = bleProcess.systemConfigPushChunks[sequence];
    final u8Pkt = buildSystemConfigPushFrame(sequence: sequence, chunk: chunk);
    SystemConfigPayloadDebug.printFrame(u8Pkt, 'system-config-apply-$sequence');
    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  /// End-of-upload marker. Command 0x1F with an empty command body.
  Future<void> sendSystemConfigApplyEnd() async {
    final u8Pkt = buildSystemConfigApplyEndFrame();
    SystemConfigPayloadDebug.printFrame(u8Pkt, 'system-config-apply-end');
    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Uint8List buildSystemConfigInfoFrame({bool previewOnly = false}) {
    return _buildSystemConfigFrame(
      instruction: false,
      body: SystemConfigPayload.infoRequestBody(),
      previewOnly: previewOnly,
    );
  }

  Uint8List buildSystemConfigPullFrame({
    required int sequence,
    required int size,
    bool previewOnly = false,
  }) {
    return _buildSystemConfigFrame(
      instruction: false,
      body: SystemConfigPayload.pullChunkRequestBody(
        sequence: sequence,
        size: size,
      ),
      previewOnly: previewOnly,
    );
  }

  Uint8List buildSystemConfigApplyEndFrame({
    bool previewOnly = false,
    int? txCount,
  }) {
    return _buildSystemConfigFrame(
      instruction: true,
      previewOnly: previewOnly,
      txCount: txCount,
    );
  }

  Uint8List buildSystemConfigPushFrame({
    required int sequence,
    required Uint8List chunk,
    bool previewOnly = false,
    int? txCount,
  }) {
    return _buildSystemConfigFrame(
      instruction: true,
      body: SystemConfigPayload.pushChunkBody(sequence: sequence, chunk: chunk),
      previewOnly: previewOnly,
      txCount: txCount,
    );
  }

  Uint8List _buildSystemConfigFrame({
    required bool instruction,
    List<int> body = const <int>[],
    bool previewOnly = false,
    int? txCount,
  }) {
    final int resolvedTx;
    if (txCount != null) {
      resolvedTx = txCount;
    } else if (previewOnly) {
      resolvedTx = u8TxPktCnt + 1;
    } else {
      u8TxPktCnt += 1;
      resolvedTx = u8TxPktCnt;
    }
    return TsFrame.build(
      _tsHeader(
        txCount: resolvedTx,
        mode:
            instruction
                ? BleConstants.mode.instruction.dbSetup
                : BleConstants.mode.request.dbSetup,
        command: BleConstants.command.systemConfig,
      ),
      body,
    );
  }

  Future<void> sendRelaySetupFetchFirstCmdPkt() async {
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbSetup,
      command: BleConstants.command.relaySetup,
      body: const <int>[BleConstants.firstRelaySetupNo],
      logName: 'relay-setup-fetch-1',
    );
  }

  Future<void> sendRelaySetupFetchSecondCmdPkt() async {
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbSetup,
      command: BleConstants.command.relaySetup,
      body: const <int>[BleConstants.secondRelaySetupNo],
      logName: 'relay-setup-fetch-2',
    );
  }

  Future<void> sendRelaySetupFetchThirdCmdPkt() async {
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbSetup,
      command: BleConstants.command.relaySetup,
      body: const <int>[BleConstants.thirdRelaySetupNo],
      logName: 'relay-setup-fetch-3',
    );
  }

  int _relayOutputModeByteForApply({
    required ValueNotifier<String> modeHex,
    required bool enabled,
    required bool test,
  }) {
    try {
      final raw = modeHex.value.trim();
      if (raw.isEmpty) throw FormatException(StringConstants.emptyRelayMode);
      return int.parse(raw, radix: 16) & BleConstants.base;
    } catch (_) {
      final cfg = OutputModeConfig(
        outputEnable: enabled ? OutputEnable.enabled : OutputEnable.disabled,
        outputMode: test ? OutputMode.test : OutputMode.normal,
        supervisionMode: SupervisionMode.normal,
      );
      final b = OutputModeCodec.encode(cfg);
      modeHex.value = OutputModeCodec.encodeHex(cfg);
      return b;
    }
  }

  int _sounderRelayOutputModeByteForApply({required int outputMaxZone}) {
    switch (outputMaxZone) {
      case 1:
        return _relayOutputModeByteForApply(
          modeHex: sounderOneRelayOutputMode,
          enabled: isSounderOneEnabled.value,
          test: isSounderOneTest.value,
        );
      case 2:
        return _relayOutputModeByteForApply(
          modeHex: sounderTwoRelayOutputMode,
          enabled: isSounderTwoEnabled.value,
          test: isSounderTwoTest.value,
        );
      default:
        return _relayOutputModeByteForApply(
          modeHex: sounderThreeRelayOutputMode,
          enabled: isSounderThreeEnabled.value,
          test: isSounderThreeTest.value,
        );
    }
  }

  int _sounderGeneralEquipmentModeByteForApply() {
    try {
      final raw = sounderGeneralMode.value.trim();
      if (raw.isEmpty) {
        throw FormatException(StringConstants.emptySounderGeneralMode);
      }
      return int.parse(raw, radix: 16) & BleConstants.base;
    } catch (_) {
      final cfg = GeneralEquipmentModeConfig(
        equipmentEnable:
            isSounderGeneralEnabled.value
                ? EquipmentEnable.enabled
                : EquipmentEnable.disabled,
        equipmentMode:
            isSounderGeneralTest.value
                ? EquipmentMode.test
                : EquipmentMode.normal,
        sounderDelay:
            isSounderGeneralDelay.value
                ? SounderDelay.enabled
                : SounderDelay.disabled,
      );
      final b = GeneralEquipmentModeCodec.encode(cfg);
      sounderGeneralMode.value = GeneralEquipmentModeCodec.encodeHex(cfg);
      return b;
    }
  }

  int _sounderZoneModeByteForApply({required int zoneMaxZone}) {
    late final ValueNotifier<String> modeHex;
    late final bool enabled;
    late final bool test;
    switch (zoneMaxZone) {
      case 1:
        modeHex = sounderZoneOneMode;
        enabled = isZoneOneEnabled.value;
        test = isZoneOneTest.value;
        break;
      case 2:
        modeHex = sounderZoneTwoMode;
        enabled = isZoneTwoEnabled.value;
        test = isZoneTwoTest.value;
        break;
      default:
        modeHex = sounderZoneThreeMode;
        enabled = isZoneThreeEnabled.value;
        test = isZoneThreeTest.value;
    }
    try {
      final raw = modeHex.value.trim();
      if (raw.isEmpty) throw FormatException(StringConstants.emptyZoneMode);
      return int.parse(raw, radix: 16) & BleConstants.base;
    } catch (_) {
      final cfg = ZoneEquipmentModeConfig(
        zoneEnable:
            enabled
                ? ZoneEquipmentEnable.enabled
                : ZoneEquipmentEnable.disabled,
        zoneMode: test ? ZoneEquipmentMode.test : ZoneEquipmentMode.normal,
        sounderDelay: ZoneSounderDelay.disabled,
      );
      final b = ZoneEquipmentModeCodec.encode(cfg);
      modeHex.value = ZoneEquipmentModeCodec.encodeHex(cfg);
      return b;
    }
  }

  int _sounderExtOutModeByteForApply({required int extMaxZone}) {
    late final ValueNotifier<String> modeHex;
    late final bool enabled;
    late final bool test;
    switch (extMaxZone) {
      case 1:
        modeHex = sounderExtOutOneMode;
        enabled = isExtOutOneEnabled.value;
        test = isExtOutOneTest.value;
        break;
      case 2:
        modeHex = sounderExtOutTwoMode;
        enabled = isExtOutTwoEnabled.value;
        test = isExtOutTwoTest.value;
        break;
      default:
        modeHex = sounderExtOutThreeMode;
        enabled = isExtOutThreeEnabled.value;
        test = isExtOutThreeTest.value;
    }
    try {
      final raw = modeHex.value.trim();
      if (raw.isEmpty) throw FormatException(StringConstants.emptyExtOutMode);
      return int.parse(raw, radix: 16) & BleConstants.base;
    } catch (_) {
      final cfg = ExtZoneEquipmentModeConfig(
        zoneEnable:
            enabled
                ? ExtZoneEquipmentEnable.enabled
                : ExtZoneEquipmentEnable.disabled,
        zoneMode:
            test ? ExtZoneEquipmentMode.test : ExtZoneEquipmentMode.normal,
      );
      final h = ExtZoneEquipmentModeCodec.encodeHex(cfg);
      modeHex.value = h;
      return int.parse(h, radix: 16) & BleConstants.base;
    }
  }

  /// Builds a SETUP_RELAY apply packet for [relayNum] (1..3). When [previewOnly]
  /// is true, the TX counter is not incremented (for offline UI debugging).
  Uint8List buildRelaySetupApplyPacket(
    int relayNum, {
    bool previewOnly = false,
  }) {
    if (relayNum < 1 || relayNum > 3) {
      throw RangeError('relayNum must be 1..3, got $relayNum');
    }

    final relayConfig = RelaySetupPayload.fromBleProcess(
      bleProcess,
      relayNum - 1,
    );
    return _buildTsSetup(
      mode: BleConstants.mode.instruction.dbSetup,
      command: BleConstants.command.relaySetup,
      body: relayConfig.toBytes(),
      advanceTx: !previewOnly,
    );
  }

  Future<void> sendRelaySetupApplyFirstCmdPkt() async {
    final u8Pkt = buildRelaySetupApplyPacket(1);

    RelaySetupPayloadDebug.printFrame(
      u8Pkt,
      label: 'SETUP_RELAY APPLY R1 (TX)',
    );
    InputSetupPayloadDebug.logBleFrame(
      'TRANSMIT',
      'relay-setup-apply-1',
      u8Pkt,
    );

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendRelaySetupApplySecondCmdPkt() async {
    final u8Pkt = buildRelaySetupApplyPacket(2);

    RelaySetupPayloadDebug.printFrame(
      u8Pkt,
      label: 'SETUP_RELAY APPLY R2 (TX)',
    );
    InputSetupPayloadDebug.logBleFrame(
      'TRANSMIT',
      'relay-setup-apply-2',
      u8Pkt,
    );

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendRelaySetupApplyThirdCmdPkt() async {
    final u8Pkt = buildRelaySetupApplyPacket(3);

    RelaySetupPayloadDebug.printFrame(
      u8Pkt,
      label: 'SETUP_RELAY APPLY R3 (TX)',
    );
    InputSetupPayloadDebug.logBleFrame(
      'TRANSMIT',
      'relay-setup-apply-3',
      u8Pkt,
    );

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendZoneSetupFetchFirstCmdPkt() async {
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbSetup,
      command: BleConstants.command.zoneSetup,
      body: const <int>[BleConstants.firstZoneSetupNo],
      logName: 'zone-setup-fetch-1',
    );
  }

  Future<void> sendZoneSetupFetchSecondCmdPkt() async {
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbSetup,
      command: BleConstants.command.zoneSetup,
      body: const <int>[BleConstants.secondZoneSetupNo],
      logName: 'zone-setup-fetch-2',
    );
  }

  Future<void> sendZoneSetupFetchThirdCmdPkt() async {
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbSetup,
      command: BleConstants.command.zoneSetup,
      body: const <int>[BleConstants.thirdZoneSetupNo],
      logName: 'zone-setup-fetch-3',
    );
  }

  /// Builds a SETUP_ZONE apply packet for [zoneNum] (1..3). When [previewOnly]
  /// is true, the TX counter is not incremented (for offline UI debugging).
  Uint8List buildZoneSetupApplyPacket(int zoneNum, {bool previewOnly = false}) {
    if (zoneNum < 1 || zoneNum > 3) {
      throw RangeError('zoneNum must be 1..3, got $zoneNum');
    }

    final zoneConfig = ZoneSetupPayload.fromBleProcess(bleProcess, zoneNum - 1);
    return _buildTsSetup(
      mode: BleConstants.mode.instruction.dbSetup,
      command: BleConstants.command.zoneSetup,
      body: zoneConfig.toBytes(),
      advanceTx: !previewOnly,
    );
  }

  Future<void> sendZoneSetupApplyFirstCmdPkt() async {
    final u8Pkt = buildZoneSetupApplyPacket(1);

    ZoneSetupPayloadDebug.printFrame(u8Pkt, label: 'SETUP_ZONE APPLY Z1 (TX)');
    InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'zone-setup-apply-1', u8Pkt);

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendZoneSetupApplySecondCmdPkt() async {
    final u8Pkt = buildZoneSetupApplyPacket(2);

    ZoneSetupPayloadDebug.printFrame(u8Pkt, label: 'SETUP_ZONE APPLY Z2 (TX)');
    InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'zone-setup-apply-2', u8Pkt);

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendZoneSetupApplyThirdCmdPkt() async {
    final u8Pkt = buildZoneSetupApplyPacket(3);

    ZoneSetupPayloadDebug.printFrame(u8Pkt, label: 'SETUP_ZONE APPLY Z3 (TX)');
    InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'zone-setup-apply-3', u8Pkt);

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendRadioSetupFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.radioSetup;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendRadioSetupApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    final String radioNameText = radioSetupName.value;
    final List<int> radioNameTextBytes = radioNameText.codeUnits;
    final radioNameTextLength = radioNameTextBytes.length;

    final initialindex = 21;
    for (int i = 0; i < 16; i++) {
      if (i < radioNameTextLength) {
        u8Pkt[initialindex + i] = radioNameTextBytes[i];
      } else {
        u8Pkt[initialindex + i] = 0x20;
      }
    }

    final String radioNoText = radioSetupNo.value.trim();

    final List<int> radioNoTextBytes =
        radioNoText.split('').map((e) => int.parse(e)).toList();

    final radioNoTextLength = radioNoTextBytes.length;

    final initialSetupNoindex = 37;
    for (int i = 0; i < 8; i++) {
      if (i < radioNoTextLength) {
        u8Pkt[initialSetupNoindex + i] =
            radioNoTextBytes[i] & BleConstants.base;
      } else {
        u8Pkt[initialSetupNoindex + i] = BleConstants.init;
      }
    }

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.radioSetup;
    u8Pkt[13] =
        isRadioSetupEnabled.value
            ? BleConstants.radioSetupEnabled
            : BleConstants.radioSetupDisabled;
    u8Pkt[14] = radioSetupModule.value & BleConstants.base;
    u8Pkt[15] =
        isRadioSetupAdvertised.value
            ? BleConstants.radioSetupAdvertised
            : BleConstants.radioSetupNotAdvertised;
    u8Pkt[16] =
        isRadioSetupConnected.value
            ? BleConstants.radioSetupConnected
            : BleConstants.radioSetupNotConnected;
    u8Pkt[17] =
        isRadioSetupProgrammed.value
            ? BleConstants.radioSetupProgrammed
            : BleConstants.radioSetupNotProgrammed;
    u8Pkt[18] =
        isRadioSetupBooted.value
            ? BleConstants.radioSetupBooted
            : BleConstants.radioSetupNotBooted;
    u8Pkt[19] =
        isRadioSetupServiced.value
            ? BleConstants.radioSetupServiced
            : BleConstants.radioSetupNotServiced;
    u8Pkt[20] = radioNameTextLength & BleConstants.base;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendModuleSetupFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.module;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.moduleSetup;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendLBusSetupFetchCmdPkt({required int lBusNo}) async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.lBusSetup;
    u8Pkt[13] = lBusNo;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendLBusEnabledBusDataFetchCmdPkt({required int lBusNo}) async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[8] = lBusNo;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.lBusEnabledBusData;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendLBusSetupApplyCmdPkt({required int lBusNo}) async {
    Uint8List u8Pkt = Uint8List(216);

    final data = lBusSetupDataList.value[lBusNo - 1];
    final String lBusDeviceText = data.deviceText;
    final List<int> lBusDeviceTextBytes = lBusDeviceText.codeUnits;
    final lBusDeviceTextLength = lBusDeviceTextBytes.length;

    final initialindex = 23;

    for (int i = 0; i < lBusDeviceTextLength; i++) {
      if (i < lBusDeviceTextLength) {
        u8Pkt[initialindex + i] = lBusDeviceTextBytes[i];
      }
    }

    final statusConfig = LBusRepeaterStatusConfig(
      enable:
          data.enabled == StringConstants.yes
              ? LBusRepeaterEnable.enabled
              : LBusRepeaterEnable.disabled,
      idLed: data.idLed == StringConstants.yes ? LBusIdLed.on : LBusIdLed.off,
    );

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.lBusSetup;
    u8Pkt[13] = lBusNo;
    u8Pkt[14] =
        lBusSetupDataList.value[lBusNo - 1].product == StringConstants.rhino103r
            ? 0x16
            : 0x00;
    u8Pkt[17] = LBusRepeaterStatusCodec.encode(statusConfig);
    u8Pkt[18] = 0x01;
    u8Pkt[19] = 0x64;
    u8Pkt[20] = lBusNo == 1 ? 0x00 : 0x02;
    u8Pkt[21] = lBusNo == 1 ? 0x50 : 0x58;
    u8Pkt[22] = lBusDeviceTextLength & BleConstants.base;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendSounderSetupRelayFetchCmdPkt({
    required int outputMaxZone,
  }) async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.sounderSetupRelay;
    u8Pkt[13] = BleConstants.firstOutputNoHigh;
    u8Pkt[14] = outputMaxZone;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = 0xFD;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendSounderSetupGeneralFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.sounderSetupGeneral;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendSounderSetupZoneFetchCmdPkt({
    required int zoneMaxZone,
  }) async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.sounderSetupZone;
    u8Pkt[13] = zoneMaxZone;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendSounderSetupExtOutFetchCmdPkt({
    required int extMaxZone,
  }) async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.sounderSetupExtOut;
    u8Pkt[13] = BleConstants.firstExtOutNoLow;
    u8Pkt[14] = extMaxZone;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendSounderSetupRelayApplyCmdPkt({
    required int outputMaxZone,
  }) async {
    Uint8List u8Pkt = Uint8List(216);

    String outputText = "";
    int outputNo = 0;
    int function = 0;
    int group = 0;

    if (outputMaxZone == 1) {
      outputText = sounderOneOutputText.value;
      outputNo = sounderOneFunctionNo.value;
      function = sounderOneRelayFunction.value;
      group = sounderOneRelayFunctionGroup.value;
    } else if (outputMaxZone == 2) {
      outputText = sounderTwoOutputText.value;
      outputNo = sounderTwoFunctionNo.value;
      function = sounderTwoRelayFunction.value;
      group = sounderTwoRelayFunctionGroup.value;
    } else if (outputMaxZone == 3) {
      outputText = sounderThreeOutputText.value;
      outputNo = sounderThreeFunctionNo.value;
      function = sounderThreeRelayFunction.value;
      group = sounderThreeRelayFunctionGroup.value;
    }

    final List<int> outputTextBytes = outputText.codeUnits;
    final outputTextLength = outputTextBytes.length;
    final initialindex = 26;

    for (int i = 0; i < outputTextLength; i++) {
      u8Pkt[initialindex + i] = outputTextBytes[i];
    }

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.sounderSetupRelay;
    u8Pkt[13] = BleConstants.sounderSetupRelayNoHigh;
    u8Pkt[14] = outputMaxZone;
    u8Pkt[15] = _sounderRelayOutputModeByteForApply(
      outputMaxZone: outputMaxZone,
    );
    u8Pkt[16] = 0x02;
    u8Pkt[20] = outputMaxZone;
    u8Pkt[21] = 0x01;
    u8Pkt[22] = outputNo;
    u8Pkt[23] = group;
    u8Pkt[24] = function;
    u8Pkt[25] = outputTextLength & BleConstants.base;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = 0xFD;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendSounderSetupGeneralApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.sounderSetupGeneral;
    u8Pkt[13] = BleConstants.sounderSetupGeneralNoHigh;
    u8Pkt[14] = _sounderGeneralEquipmentModeByteForApply();
    u8Pkt[15] = sounderGeneralAction.value;
    u8Pkt[18] = (sounderGeneralDelay.value >> 8) & BleConstants.base;
    u8Pkt[19] = sounderGeneralDelay.value & BleConstants.base;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendSounderSetupZoneApplyCmdPkt({
    required int zoneMaxZone,
  }) async {
    Uint8List u8Pkt = Uint8List(216);

    int zoneAction = 0;

    if (zoneMaxZone == 1) {
      zoneAction = zoneOneAction.value;
    } else if (zoneMaxZone == 2) {
      zoneAction = zoneTwoAction.value;
    } else if (zoneMaxZone == 3) {
      zoneAction = zoneThreeAction.value;
    }

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.sounderSetupZone;
    u8Pkt[13] = zoneMaxZone;
    u8Pkt[14] = BleConstants.sounderSetupZoneNoHigh;
    u8Pkt[15] = _sounderZoneModeByteForApply(zoneMaxZone: zoneMaxZone);
    u8Pkt[16] = zoneAction;
    u8Pkt[19] = (sounderGeneralDelay.value >> 8) & BleConstants.base;
    u8Pkt[20] = sounderGeneralDelay.value & BleConstants.base;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendSounderSetupExtOutApplyCmdPkt({
    required int extMaxZone,
  }) async {
    Uint8List u8Pkt = Uint8List(216);

    int extOutCountdownAction = 0;
    int extOutHoldAction = 0;
    int extOutReleaseAction = 0;

    if (extMaxZone == 1) {
      extOutCountdownAction = extoutOneCountdownAction.value;
      extOutHoldAction = extoutOneHoldAction.value;
      extOutReleaseAction = extoutOneReleaseAction.value;
    } else if (extMaxZone == 2) {
      extOutCountdownAction = extoutTwoCountdownAction.value;
      extOutHoldAction = extoutTwoHoldAction.value;
      extOutReleaseAction = extoutTwoReleaseAction.value;
    } else if (extMaxZone == 3) {
      extOutCountdownAction = extoutThreeCountdownAction.value;
      extOutHoldAction = extoutThreeHoldAction.value;
      extOutReleaseAction = extoutThreeReleaseAction.value;
    }

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.sounderSetupExtOut;
    u8Pkt[13] = BleConstants.sounderSetupExtOutNoLow;
    u8Pkt[14] = extMaxZone;
    u8Pkt[15] = _sounderExtOutModeByteForApply(extMaxZone: extMaxZone);
    u8Pkt[16] = extOutCountdownAction;
    u8Pkt[17] = extOutHoldAction;
    u8Pkt[18] = extOutReleaseAction;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendServiceDueFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.serviceDue;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendServiceDueApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    final String serviceDueCompanyText = serviceDueCompany.value;
    final String serviceDueContactText = serviceDueContact.value;
    final List<int> serviceDueCompanyTextBytes =
        serviceDueCompanyText.codeUnits;
    final List<int> serviceDueContactTextBytes =
        serviceDueContactText.codeUnits;
    final int serviceDueCompanyTextLength = serviceDueCompanyTextBytes.length;
    final int serviceDueContactTextLength = serviceDueContactTextBytes.length;
    final serviceDueCompanyTextInitialIndex = 21;
    final serviceDueContactTextInitialIndex = 35;

    for (int i = 0; i < serviceDueCompanyTextLength; i++) {
      u8Pkt[serviceDueCompanyTextInitialIndex + i] =
          serviceDueCompanyTextBytes[i];
    }

    for (int i = 0; i < serviceDueContactTextLength; i++) {
      u8Pkt[serviceDueContactTextInitialIndex + i] =
          serviceDueContactTextBytes[i];
    }

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.serviceDue;
    u8Pkt[13] = (serviceDueYear.value >> 8) & BleConstants.base;
    u8Pkt[14] = serviceDueYear.value & BleConstants.base;
    u8Pkt[15] = serviceDueMonth.value & BleConstants.base;
    u8Pkt[16] = serviceDueDay.value & BleConstants.base;
    u8Pkt[17] = serviceDueHour.value & BleConstants.base;
    u8Pkt[18] = serviceDueMinute.value & BleConstants.base;
    u8Pkt[19] = serviceDueReminder.value;
    u8Pkt[20] = serviceDueCompanyTextLength & BleConstants.base;
    u8Pkt[34] = serviceDueContactTextLength & BleConstants.base;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendPanelPropertiesSetupFetchCmdPkt() async {
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbSetup,
      command: BleConstants.command.panelPropertiesSetup,
      logName: 'panel-properties-fetch',
    );
  }

  /// Builds the SETUP_PANEL_PROPERTIES apply packet. When [previewOnly] is true,
  /// the TX counter is not incremented (for offline UI debugging).
  Uint8List buildPanelPropertiesSetupApplyPacket({bool previewOnly = false}) {
    final config = PanelPropertiesSetupPayload.fromBleProcess(bleProcess);
    return _buildTsSetup(
      mode: BleConstants.mode.instruction.dbSetup,
      command: BleConstants.command.panelPropertiesSetup,
      body: config.toBytes(),
      advanceTx: !previewOnly,
    );
  }

  Future<void> sendPanelPropertiesSetupApplyCmdPkt() async {
    final u8Pkt = buildPanelPropertiesSetupApplyPacket();

    PanelPropertiesSetupPayloadDebug.printFrame(
      u8Pkt,
      label: 'SETUP_PANEL_PROPERTIES APPLY (TX)',
    );
    PanelPropertiesSetupPayloadDebug.logPacket(
      'TRANSMIT',
      'panel-properties-apply',
      u8Pkt,
    );
    PanelPropertiesSetupPayloadDebug.logStruct('apply-tx', u8Pkt);
    InputSetupPayloadDebug.logBleFrame(
      'TRANSMIT',
      'panel-properties-apply',
      u8Pkt,
    );

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendAccessCodeSetupFetchCmdPkt({
    required int accessCodeNo,
  }) async {
    await _sendTsSetup(
      mode: BleConstants.mode.request.dbSetup,
      command: BleConstants.command.accessCodeSetup,
      body: <int>[accessCodeNo & BleConstants.base],
      logName: 'access-code-setup-fetch',
    );
  }

  /// Builds a SETUP_ACCESS_CODE apply packet for [accessCodeNo] (1..8). When
  /// [previewOnly] is true, the TX counter is not incremented (for offline UI
  /// debugging).
  Uint8List buildAccessCodeSetupApplyPacket(
    int accessCodeNo, {
    bool previewOnly = false,
  }) {
    if (accessCodeNo < 1 || accessCodeNo > 8) {
      throw RangeError('accessCodeNo must be 1..8, got $accessCodeNo');
    }

    final config = PanelAccessLvlSetupPayload.fromBleManager(
      this,
      accessCodeNo - 1,
    );
    return _buildTsSetup(
      mode: BleConstants.mode.instruction.dbSetup,
      command: BleConstants.command.accessCodeSetup,
      body: config.toBytes(),
      advanceTx: !previewOnly,
    );
  }

  Future<void> sendAccessCodeSetupApplyCmdPkt({
    required int accessCodeNo,
  }) async {
    final u8Pkt = buildAccessCodeSetupApplyPacket(accessCodeNo);

    PanelAccessLvlSetupPayloadDebug.printFrame(
      u8Pkt,
      label: 'SETUP_ACCESS APPLY #$accessCodeNo (TX)',
    );
    InputSetupPayloadDebug.logBleFrame(
      'TRANSMIT',
      'access-code-setup-apply',
      u8Pkt,
    );

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }

  Future<void> sendPanelInfoPanelIdFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.panelInfoPanelId;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendPanelInfoDateTimeFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.ctrl;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.panelInfoDateTime;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendPanelInfoEventReminderDelayFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.panelInfoEventReminderDelay;
    u8Pkt[13] = BleConstants.adcInput;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendPanelInfoPanelIdApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    final String panelNameText = panelInfoPanelName.value;
    final List<int> panelNameTextBytes = panelNameText.codeUnits;
    final panelNameTextLength = panelNameTextBytes.length;
    final initialindex = 19;

    for (int i = 0; i < panelNameTextLength; i++) {
      if (i < panelNameTextLength) {
        u8Pkt[initialindex + i] = panelNameTextBytes[i];
      }
    }

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.panelInfoPanelId;
    u8Pkt[16] = panelInfoPanelNo.value;
    u8Pkt[18] = panelNameTextLength & BleConstants.base;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendPanelInfoDateTimeApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.ctrl;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.panelInfoDateTime;
    u8Pkt[13] = (panelInfoYear.value >> 8) & BleConstants.base;
    u8Pkt[14] = panelInfoYear.value & BleConstants.base;
    u8Pkt[15] = panelInfoMonth.value & BleConstants.base;
    u8Pkt[16] = panelInfoDay.value & BleConstants.base;
    u8Pkt[17] = panelInfoHour.value & BleConstants.base;
    u8Pkt[18] = panelInfoMinute.value & BleConstants.base;
    u8Pkt[19] = panelInfoSecond.value & BleConstants.base;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendPanelInfoEventReminderDelayApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.panelInfoEventReminderDelay;
    u8Pkt[13] = BleConstants.adcInput;
    u8Pkt[14] = BleConstants.adcInputPage;
    u8Pkt[15] = (panelInfoEventReminderDelay.value >> 8) & BleConstants.base;
    u8Pkt[16] = panelInfoEventReminderDelay.value & BleConstants.base;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendGeneralModuleLvlTimeOutFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.generalModuleLvlTimeOut;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendGeneralModuleSilenceBuzzerLvlFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.generalModuleSilenceBuzzerLvl;
    u8Pkt[13] = BleConstants.buzzerState;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendGeneralModuleSilenceSounderLvlFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.generalModuleSilenceSounderLvl;
    u8Pkt[13] = BleConstants.sounderState;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendGeneralModuleResetLvlFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.generalModuleResetLvl;
    u8Pkt[13] = BleConstants.resetState;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendGeneralModuleFaultLatchingFetchCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.request.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.generalModuleFaultLatching;
    u8Pkt[13] = BleConstants.faultLatchingState;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendGeneralModuleLvlTimeOutApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.generalModuleLvlTimeOut;
    u8Pkt[14] = BleConstants.adcInputPage;
    u8Pkt[15] = (generalModuleLvlTimeOut.value >> 8) & BleConstants.base;
    u8Pkt[16] = generalModuleLvlTimeOut.value & BleConstants.base;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendGeneralModuleSilenceBuzzerLvlApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.generalModuleSilenceBuzzerLvl;
    u8Pkt[13] = BleConstants.buzzerState;
    u8Pkt[14] = generalModuleSilenceBuzzerLvl.value + 1;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendGeneralModuleSilenceSounderLvlApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.generalModuleSilenceSounderLvl;
    u8Pkt[13] = BleConstants.sounderState;
    u8Pkt[14] = generalModuleSilenceSounderLvl.value + 2;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendGeneralModuleResetLvlApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.generalModuleResetLvl;
    u8Pkt[13] = BleConstants.resetState;
    u8Pkt[14] = generalModuleResetLvl.value + 2;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendGeneralModuleFaultLatchingApplyCmdPkt() async {
    Uint8List u8Pkt = Uint8List(216);

    u8TxPktCnt += 1;

    u8Pkt[0] = BleConstants.sot;
    u8Pkt[1] = BleConstants.des;
    u8Pkt[2] = BleConstants.ori;
    u8Pkt[3] = BleConstants.type.nrm;
    u8Pkt[4] = u8TxPktCnt & BleConstants.base;
    u8Pkt[5] = u8RxPktCnt & BleConstants.base;
    u8Pkt[6] = BleConstants.network.radio;
    u8Pkt[10] = BleConstants.mode.instruction.dbSetup;
    u8Pkt[11] = BleConstants.socket.radio;
    u8Pkt[12] = BleConstants.command.generalModuleFaultLatching;
    u8Pkt[13] = BleConstants.faultLatchingState;
    u8Pkt[14] = generalModuleFaultLatching.value;

    int checksum = toolsFletcherChecksum(u8Pkt.sublist(0, 213));

    u8Pkt[213] = (checksum >> 8) & BleConstants.base;
    u8Pkt[214] = checksum & BleConstants.base;
    u8Pkt[215] = BleConstants.eot;

    await sendSmallDataFrame(0x1000, 216, u8Pkt);
  }

  Future<void> sendDiagnosticsSetupFetchCmdPkt() async {
    final u8Pkt = _buildTsSetup(
      mode: BleConstants.mode.request.module,
      command: BleConstants.command.diagnosticsSetupFetch,
    );

    InputSetupPayloadDebug.logBleFrame('TRANSMIT', 'diagnostics-fetch', u8Pkt);

    await sendSmallDataFrame(0x1000, u8Pkt.length, u8Pkt);
  }
}
