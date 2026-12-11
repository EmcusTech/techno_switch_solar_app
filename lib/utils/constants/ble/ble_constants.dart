import 'package:Technoswitch/ble/blue_plus_adapter.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';

abstract final class BleConstants {
  const BleConstants._();

  // UUIDs
  static const String primaryServiceUuid = StringConstants.bleServiceUuid;
  static const String primaryReadCharUuid = StringConstants.bleNotifyUuid;
  static const String primaryWriteCharUuid = StringConstants.bleWriteUuid;

  static final Uuid primaryService = Uuid.parse(primaryServiceUuid);
  static final Uuid primaryReadChar = Uuid.parse(primaryReadCharUuid);
  static final Uuid primaryWriteChar = Uuid.parse(primaryWriteCharUuid);

  // initialize
  static const int init = 0x00;

  // Frame
  static const int sot = 0xFE;
  static const int des = 0x01;
  static const int ori = 0x00;
  static const int eot = 0xFD;

  // Sequence Numbers
  static const int txPkNoInit = 0x00;
  static const int rxPkNoInit = 0x00;

  // Groups
  static const type = _BleType();
  static const network = _BleNetwork();
  static const mode = _BleMode();
  static const socket = _BleSocket();
  static const command = _BleCommand();
  static const engineeringMajor = _EngineeringMajorCommand();
  static const engineeringTest = _EngineeringTestCommand();
  static const engineeringRelay = _EngineeringRelayTarget();
  static const engineeringSounder = _EngineeringSounderTarget();
  static const engineeringKeypad = _EngineeringKeypadTarget();
  static const ctrlStatus = _CtrlMsgStatus();
  static const accessKeyLevel = _AccessKeyLevel();
  static const firmware = _BleFirmware();

  // CONTROL_RES_EVENT_REPORT
  static const ctrlResEvtReport = _ControlResEventReport();

  // General Constants
  static const int base = 0xFF;
  static const int baseFF = 0xFFFF;
  static const int extZoneNo = 0x01;
  static const int extZoneTriggerArea = 0x01;
  static const int extZoneValveDelay = 0x1E;
  static const int extZoneExtractionTimeHigh = 0x00;
  static const int extZoneExtractionTimeLow = 0x3C;
  static const int extZoneExtractionDelayHigh = 0x03;
  static const int extZoneExtractionDelayLow = 0x84;
  static const int inputSetupNoHigh = 0x00;
  static const int inputSetupNoLow = 0x01;
  static const int inputSetupType = 0x02;
  static const int inputSetupTypeParams = 0x01;
  static const int firstOutputNoHigh = 0x00;
  static const int firstOutputNoLow = 0x04;
  static const int secondOutputNoHigh = 0x00;
  static const int secondtOutputNoLow = 0x05;
  static const int thirdOutputNoHigh = 0x00;
  static const int thirdtOutputNoLow = 0x06;
  static const int outputSetupType = 0x01;
  static const int firstOutputSetupTypeParams = 0x03;
  static const int secondOutputSetupTypeParams = 0x04;
  static const int thirdOutputSetupTypeParams = 0x05;
  static const int firstZoneSetupNo = 0x01;
  static const int secondZoneSetupNo = 0x02;
  static const int thirdZoneSetupNo = 0x03;
  static const int firstRelaySetupNo = 0x01;
  static const int secondRelaySetupNo = 0x02;
  static const int thirdRelaySetupNo = 0x03;
  static const int radioSetupEnabled = 0x01;
  static const int radioSetupDisabled = 0x00;
  static const int radioSetupAdvertised = 0x01;
  static const int radioSetupNotAdvertised = 0x00;
  static const int radioSetupConnected = 0x01;
  static const int radioSetupNotConnected = 0x00;
  static const int radioSetupProgrammed = 0x01;
  static const int radioSetupNotProgrammed = 0x00;
  static const int radioSetupBooted = 0x01;
  static const int radioSetupNotBooted = 0x00;
  static const int radioSetupServiced = 0x01;
  static const int radioSetupNotServiced = 0x00;
  static const int firstExtOutNoHigh = 0x00;
  static const int firstExtOutNoLow = 0x01;
  static const int sounderSetupRelayNoHigh = 0x00;
  static const int sounderSetupRelayNoLow = 0x01;
  static const int sounderSetupGeneralNoHigh = 0x00;
  static const int sounderSetupGeneralNoLow = 0x01;
  static const int sounderSetupZoneNoHigh = 0x00;
  static const int sounderSetupZoneNoLow = 0x01;
  static const int sounderSetupExtOutNoHigh = 0x00;
  static const int sounderSetupExtOutNoLow = 0x01;
  static const int adcInput = 0x04;
  static const int adcInputPage = 0x01;
  static const int buzzerState = 0x09;
  static const int sounderState = 0x0A;
  static const int resetState = 0x0C;
  static const int faultLatchingState = 0x12;

  /// Request control (`0x03`) for event-log and config download.
  /// Instruction control (`0x83`) for firmware upgrade and config upload.
  static int modeForBulkTransfer(int kind) {
    if (kind == command.transferFirmwareUpgrade ||
        kind == command.transferSystemConfigUpload) {
      return mode.instruction.ctrl;
    }
    return mode.request.ctrl;
  }
}

class _BleType {
  const _BleType();

  final int poll = 0x00;
  final int nrm = 0x01;
  final int ack = 0x02;
  final int nak = 0x03;
  final int net = 0x04;
  final int syn = 0x05;
}

class _BleNetwork {
  const _BleNetwork();

  final int modules = 0x00;
  final int panels = 0x01;
  final int repeaters = 0x02;
  final int setup = 0x03;
  final int server = 0x04;
  final int radio = 0x05;
}

class _BleMode {
  const _BleMode();

  final request = const _BleRequestMode();
  final instruction = const _BleInstructionMode();
}

class _BleRequestMode {
  const _BleRequestMode();

  final int module = 0x00;
  final int dbSetup = 0x01;
  final int dbStatus = 0x02;
  final int ctrl = 0x03;
}

class _BleInstructionMode {
  const _BleInstructionMode();

  final int module = 0x80;
  final int dbSetup = 0x81;
  final int dbStatus = 0x82;
  final int ctrl = 0x83;
}

class _BleSocket {
  const _BleSocket();

  final int panel = 0x00;
  final int solarSetup = 0x01;
  final int solarEmulation = 0x02;
  final int server = 0x03;
  final int radio = 0x04;
}

class _BleCommand {
  const _BleCommand();

  final int moduleId = 0x01;
  final int ctrlAcces = 0x04;
  final int ctrlResEventReport = 0x0B;

  /// `enCMD_CNTRL_ENGINEERING_MODE`.
  final int engineeringMode = 0x10;
  final int bleJump = 0x1002;
  final int startFirmware = 0x1001;
  final int sendFirmware = 0x1002;
  final int sendFirstFirmwarePktAfterSkip = 0x1003;
  final int endFirmware = 0x1004;
  final int extOutSetup = 0x15;
  final int extOutStatus = 0x15;
  final int dipSetting = 0x1C;
  final int inputSetup = 0x06;
  final int inputStatus = 0x06;
  final int relaySetup = 0x07;
  final int zoneSetup = 0x04;
  final int radioSetup = 0x1D;
  final int moduleSetup = 0x01;
  final int lBusSetup = 0x10;
  final int lBusEnabledBusData = 0x01;

  /// Single sounder struct command. Replaces the old relay/general/zone/ext-out
  /// sounder commands.
  final int newStructSounderCommand = 0x1E;

  /// Whole `st_system_config_def` pull and push.
  final int systemConfig = 0x1F;

  /// Packed `st_panel_date_time_def`. Firmware uses the same command number as
  /// [systemConfig]; the active session decides which handler runs.
  final int panelDateTime = 0x1F;
  final int sounderSetup = 0x07;
  final int sounderSetupGeneral = 0x14;
  final int sounderSetupRelay = 0x07;
  final int sounderSetupZone = 0x19;
  final int sounderSetupExtOut = 0x1B;
  final int serviceDue = 0x18;
  final int panelPropertiesSetup = 0x0F;
  final int accessCodeSetup = 0x03;
  final int panelInfoPanelId = 0x08;
  final int panelInfoDateTime = 0x01;
  final int panelInfoEventReminderDelay = 0x09;
  final int generalModuleLvlTimeOut = 0x09;
  final int generalModuleSilenceBuzzerLvl = 0x15;
  final int generalModuleSilenceSounderLvl = 0x15;
  final int generalModuleResetLvl = 0x15;
  final int generalModuleFaultLatching = 0x15;
  final int diagnosticsSetupFetch = 0x09;
  final int newEventLogStart = 0x0C;
  final int newEventLogFetch = 0x0D;
  final int newEventLogEnd = 0x0E;

  /// Live session boundary. Payload byte 1 starts, 2 ends.
  /// Same number as [panelPropertiesSetup]; only a live session treats it as this.
  final int liveEvent = 0x0F;

  /// Firmware upgrade finished. Instruction control mode, payload byte 0 = 1.
  /// Same number as [liveEvent]; the panel replies on this command.
  final int firmwareUpgradeComplete = 0x0F;

  /// Pushed live event records, one or more packed event logs.
  /// Same number as [lBusSetup]; only a live session treats it as this.
  final int liveEventData = 0x10;
  final int liveEventActionStart = 1;
  final int liveEventActionEnd = 2;

  /// Byte in the shared start command. Firmware selects the transfer from it.
  final int transferFirmwareUpgrade = 1;
  final int transferEventLog = 2;
  final int transferSystemConfigDownload = 3;
  final int transferSystemConfigUpload = 4;
}

class _CtrlMsgStatus {
  const _CtrlMsgStatus();

  final int ack = 0x02;
  final int validAccess = 0x02;
  final int invalidKey = 0x04;
  final int invalidCmd = 0x05;
  final int invalidPacket = 0x06;
  final int accessDenied = 0x07;
  final int bleWorking = 0x08;
  final int usbWorking = 0x09;
}

/// First engineering-mode payload byte.
class _EngineeringMajorCommand {
  const _EngineeringMajorCommand();

  final int testMode = 0x01;
  final int restartPanel = 0x02;
  final int defaultConfig = 0x03;
  final int eraseEventLogs = 0x04;

  /// Log label for a major command whose other payload bytes are 0.
  String logName(int major) {
    if (major == restartPanel) return 'restart-panel';
    if (major == defaultConfig) return 'default-config';
    if (major == eraseEventLogs) return 'erase-event-logs';
    return 'engineering-mode';
  }
}

/// Second engineering-mode payload byte for test mode.
class _EngineeringTestCommand {
  const _EngineeringTestCommand();

  final int led = 0x01;
  final int keypad = 0x02;
  final int buzzer = 0x03;
  final int relay = 0x04;
  final int sounder = 0x05;

  /// Log label for the test that was sent. The control reply does not echo it.
  /// [target] is the third payload byte. Relay and sounder tests use it to
  /// name which output was sent.
  String logName(int category, {int target = 0}) {
    if (category == led) return 'led-test';
    if (category == keypad) return _keypadLogName(target);
    if (category == buzzer) return 'buzzer-test';
    if (category == relay) return _relayLogName(target);
    if (category == sounder) return _sounderLogName(target);
    return 'engineering-test';
  }

  String _relayLogName(int target) {
    final relayTarget = BleConstants.engineeringRelay;
    if (target == relayTarget.fire) return 'fire-relay';
    if (target == relayTarget.fault) return 'fault-relay';
    if (target == relayTarget.relay1) return 'relay-1';
    if (target == relayTarget.relay2) return 'relay-2';
    if (target == relayTarget.relay3) return 'relay-3';
    return 'relay-test';
  }

  String _sounderLogName(int target) {
    final sounderTarget = BleConstants.engineeringSounder;
    if (target == sounderTarget.sounder1) return 'sounder-1';
    if (target == sounderTarget.sounder2) return 'sounder-2';
    if (target == sounderTarget.sounder3) return 'sounder-3';
    return 'sounder-test';
  }

  String _keypadLogName(int target) {
    if (target >= BleConstants.engineeringKeypad.silenceBuzzer &&
        target <= BleConstants.engineeringKeypad.extRelease) {
      return 'keypad-$target';
    }
    return 'keypad-test';
  }
}

/// Third engineering-mode payload byte for a relay test. Index starts at 1.
class _EngineeringRelayTarget {
  const _EngineeringRelayTarget();

  final int fire = 0x01;
  final int fault = 0x02;
  final int relay1 = 0x03;
  final int relay2 = 0x04;
  final int relay3 = 0x05;
}

/// Third engineering-mode payload byte for a sounder test. Index starts at 1.
class _EngineeringSounderTarget {
  const _EngineeringSounderTarget();

  final int sounder1 = 0x01;
  final int sounder2 = 0x02;
  final int sounder3 = 0x03;
}

/// Third engineering-mode payload byte for a keypad test. Index starts at 1.
class _EngineeringKeypadTarget {
  const _EngineeringKeypadTarget();

  final int silenceBuzzer = 0x01;
  final int silenceAlarm = 0x02;
  final int soundAlarm = 0x03;
  final int reset = 0x04;
  final int disable = 0x05;
  final int test = 0x06;
  final int scroll = 0x07;
  final int extRelease = 0x08;
}

class _AccessKeyLevel {
  const _AccessKeyLevel();

  final int wrong = 0;
  final int level2 = 2;
  final int level3 = 3;
  final int level4 = 4;
}

class _BleFirmware {
  const _BleFirmware();

  final int firmwareType = 0x02;
  final int firmwarelen = 0x01;
  final int firmwareData = 0x00;
}

class _ControlResEventReport {
  const _ControlResEventReport();

  final evtBufferMask = const _EventBufferMask();
  final evtBufferMode = const _EventBufferMode();
}

class _EventBufferMask {
  const _EventBufferMask();

  final int localEvtPrinter = 0x00;
  final int setupEvtPrinter = 0x01;
  final int serverEvtPrinter = 0x02;
  final int radioEvtPrinter = 0x03;
  final int gatewayEvtPrinter = 0x04;
}

class _EventBufferMode {
  const _EventBufferMode();

  final int start = 0x00;
  final int stop = 0x01;
}
