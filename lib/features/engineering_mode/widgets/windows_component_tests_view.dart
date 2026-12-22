import 'dart:async';
import 'dart:math' show pi;

import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/ble_process.dart';
import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/ble/ble_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:flutter_svg/svg.dart';
import 'package:lottie/lottie.dart';

enum _LedStep { ready, running, observation, recorded }

enum _KeypadPhase { ready, prompt, result, done }

/// Component tests opened from Engineering Mode.
class WindowsComponentTestsView extends StatefulWidget {
  const WindowsComponentTestsView({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  State<WindowsComponentTestsView> createState() =>
      _WindowsComponentTestsViewState();
}

class _WindowsComponentTestsViewState extends State<WindowsComponentTestsView> {
  static final List<_EngineeringTestChoice> _tests = [
    _EngineeringTestChoice(
      StringConstants.ledTest,
      AssetConstants.engModeLedTestIcon,
      BleConstants.engineeringTest.led,
    ),
    _EngineeringTestChoice(
      StringConstants.keypadTest,
      AssetConstants.engModeKeypadTestIcon,
      BleConstants.engineeringTest.keypad,
    ),
    _EngineeringTestChoice(
      StringConstants.buzzerTest,
      AssetConstants.engModeBuzzerTestIcon,
      BleConstants.engineeringTest.buzzer,
    ),
    _EngineeringTestChoice(
      StringConstants.relayTest,
      AssetConstants.engModeRelayTestIcon,
      BleConstants.engineeringTest.relay,
    ),
    _EngineeringTestChoice(
      StringConstants.sounderTest,
      AssetConstants.engModeSounderTestIcon,
      BleConstants.engineeringTest.sounder,
    ),
  ];

  _LedStep _step = _LedStep.ready;
  String? _error;
  int _run = 0;
  int _selected = 0;
  int _index = 0;
  _KeypadPhase _keypadPhase = _KeypadPhase.ready;
  bool _keypadPassed = false;
  bool _keypadAllPassed = true;
  final List<bool?> _keypadResults = List<bool?>.filled(8, null);
  Duration _buzzerElapsed = Duration.zero;
  bool _buzzerPassed = true;
  Timer? _buzzerTimer;
  Timer? _keypadTimer;
  Timer? _ledBlinkTimer;
  bool _ledLit = false;
  bool _waitingAck = false;
  bool _pickingLedFaults = false;
  int _ledFaultPage = 0;
  final Set<int> _ledFaults = <int>{};
  bool _showingIndexedSummary = false;
  final List<bool> _indexedWorking = <bool>[];

  static const Duration _buzzerDuration = Duration(seconds: 5);
  static const Duration _keypadReplyTimeout = Duration(seconds: 15);
  static const Duration _keypadResultPause = Duration(milliseconds: 1500);
  static const int _ledFaultPageSize = 7;
  static const List<String> _ledNames = <String>[
    'General Fire',
    'General Fault',
    'General Disable',
    'Test',
    'Supply Fault',
    'System Fault',
    'Sounder Fault / Disabled',
    'Controls Enabled',
    'Power On',
    'Zone Fire 1',
    'Zone Fire 2',
    'Zone Fire 3',
    'Zone Fault In Test / Disabled 1',
    'Zone Fault In Test / Disabled 2',
    'Zone Fault In Test / Disabled 3',
    'Silence Buzzer',
    'Silence Alarm',
    'Sound Alarm',
    '1st Stage Active',
    'Release Initiated',
    'Extinguishant Released',
    'Extinguishant Fault',
    'Release Disabled',
    'Hold Active',
    'Release Mode Manual Only',
    'Release Mode Automatic & Manual',
    'BLE',
    'Ac Fault',
    'Battery Fault',
    'Charger Fault',
    'Earth Fault',
    'Aux 24v DC Fault',
    'SNDR 1 Fault',
    'SNDR 2 Fault',
    'SNDR 3 Fault',
    'PROG IN 1',
    'Hold Fault',
    'TEC-NET Fault',
    'L-Bus Fault',
    'Service',
  ];

  static final List<_IndexedChoice> _relays = [
    _IndexedChoice(
      BleConstants.engineeringRelay.fire,
      StringConstants.startFireRelay,
      StringConstants.fireRelayObservation,
    ),
    _IndexedChoice(
      BleConstants.engineeringRelay.fault,
      StringConstants.startFaultRelay,
      StringConstants.faultRelayObservation,
    ),
    _IndexedChoice(
      BleConstants.engineeringRelay.relay1,
      StringConstants.startRelay1,
      StringConstants.relay1Observation,
    ),
    _IndexedChoice(
      BleConstants.engineeringRelay.relay2,
      StringConstants.startRelay2,
      StringConstants.relay2Observation,
    ),
    _IndexedChoice(
      BleConstants.engineeringRelay.relay3,
      StringConstants.startRelay3,
      StringConstants.relay3Observation,
    ),
  ];

  static final List<_IndexedChoice> _sounders = [
    _IndexedChoice(
      BleConstants.engineeringSounder.sounder1,
      StringConstants.startSounder1,
      StringConstants.sounder1Observation,
    ),
    _IndexedChoice(
      BleConstants.engineeringSounder.sounder2,
      StringConstants.startSounder2,
      StringConstants.sounder2Observation,
    ),
    _IndexedChoice(
      BleConstants.engineeringSounder.sounder3,
      StringConstants.startSounder3,
      StringConstants.sounder3Observation,
    ),
  ];

  static final List<_KeypadButton> _keypadButtons = [
    _KeypadButton(
      BleConstants.engineeringKeypad.silenceBuzzer,
      StringConstants.pressSilenceBuzzer,
      StringConstants.silenceBuzzerWorking,
      AssetConstants.engModeKeypadTestSilenceBuzzerIcon,
      12,
    ),
    _KeypadButton(
      BleConstants.engineeringKeypad.silenceAlarm,
      StringConstants.pressSilenceAlarm,
      StringConstants.silenceAlarmWorking,
      AssetConstants.engModeKeypadTestSilenceAlarmIcon,
      24,
    ),
    _KeypadButton(
      BleConstants.engineeringKeypad.soundAlarm,
      StringConstants.pressSoundAlarm,
      StringConstants.soundAlarmWorking,
      AssetConstants.engModeKeypadTestSoundAlarmIcon,
      36,
    ),
    _KeypadButton(
      BleConstants.engineeringKeypad.reset,
      StringConstants.pressReset,
      StringConstants.resetWorking,
      AssetConstants.engModeRetestIcon,
      48,
    ),
    _KeypadButton(
      BleConstants.engineeringKeypad.disable,
      StringConstants.pressDisable,
      StringConstants.disableWorking,
      AssetConstants.engModeKeypadTestDisableIcon,
      60,
    ),
    _KeypadButton(
      BleConstants.engineeringKeypad.test,
      StringConstants.pressTest,
      StringConstants.testWorking,
      AssetConstants.engModeKeypadTestTestIcon,
      72,
    ),
    _KeypadButton(
      BleConstants.engineeringKeypad.scroll,
      StringConstants.pressScroll,
      StringConstants.scrollWorking,
      AssetConstants.engModeKeypadTestScrollIcon,
      84,
    ),
    _KeypadButton(
      BleConstants.engineeringKeypad.extRelease,
      StringConstants.pressExtRelease,
      StringConstants.extReleaseWorking,
      AssetConstants.engModeKeypadTestExtOutIcon,
      100,
    ),
  ];

  _EngineeringTestChoice get _test => _tests[_selected];

  bool get _isBuzzer => _test.category == BleConstants.engineeringTest.buzzer;

  bool get _isRelay => _test.category == BleConstants.engineeringTest.relay;

  bool get _isSounder => _test.category == BleConstants.engineeringTest.sounder;

  bool get _isKeypad => _test.category == BleConstants.engineeringTest.keypad;

  bool get _isIndexed => _isRelay || _isSounder;

  int get _ledFaultPageCount =>
      (_ledNames.length + _ledFaultPageSize - 1) ~/ _ledFaultPageSize;

  List<_IndexedChoice> get _choices => _isSounder ? _sounders : _relays;

  _IndexedChoice get _choice => _choices[_index];

  _KeypadButton get _keypadButton => _keypadButtons[_index];

  BleProcess get _process => widget.controller.bleController.bleProcess;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(
      const AssetImage(AssetConstants.engModeLedTestPanelInactive),
      context,
    );
    precacheImage(
      const AssetImage(AssetConstants.engModeLedTestPanelActive),
      context,
    );
  }

  @override
  void dispose() {
    _run++;
    _stopBuzzerTimer();
    _stopKeypadTimer();
    _stopLedBlink();
    if (!DemoBle.enabled) {
      _process.cancelEngineeringTest();
    }
    super.dispose();
  }

  void _stopBuzzerTimer() {
    _buzzerTimer?.cancel();
    _buzzerTimer = null;
  }

  void _stopKeypadTimer() {
    _keypadTimer?.cancel();
    _keypadTimer = null;
  }

  void _startLedBlink() {
    _stopLedBlink();
    _ledBlinkTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      setState(() => _ledLit = !_ledLit);
    });
  }

  void _stopLedBlink() {
    _ledBlinkTimer?.cancel();
    _ledBlinkTimer = null;
    _ledLit = false;
  }

  Future<void> _sendKeypadStep() async {
    if (_waitingAck) return;
    final int run = ++_run;
    final _KeypadButton button = _keypadButtons[_index];
    _stopKeypadTimer();
    _waitingAck = true;
    setState(() {
      _error = null;
      _keypadPhase = _KeypadPhase.prompt;
    });
    try {
      final int status;
      if (DemoBle.enabled) {
        await Future<void>.delayed(const Duration(milliseconds: 800));
        status = BleConstants.ctrlStatus.ack;
      } else {
        status = await _process.startEngineeringTest(
          _test.category,
          target: button.index,
          timeout: _keypadReplyTimeout,
          acceptInvalidKey: true,
        );
      }
      if (!mounted || run != _run) return;
      _waitingAck = false;
      final bool passed = status == BleConstants.ctrlStatus.ack;
      final bool last = _index >= _keypadButtons.length - 1;
      setState(() {
        _keypadPassed = passed;
        _keypadResults[_index] = passed;
        if (!passed) _keypadAllPassed = false;
        _keypadPhase = _KeypadPhase.result;
      });
      _keypadTimer = Timer(_keypadResultPause, () {
        if (!mounted || run != _run) return;
        if (last) {
          setState(() => _keypadPhase = _KeypadPhase.done);
          return;
        }
        setState(() {
          _index++;
          _error = null;
          _keypadPhase = _KeypadPhase.prompt;
        });
      });
    } catch (error) {
      if (!mounted || run != _run) return;
      setState(() {
        _waitingAck = false;
        _keypadPhase = _KeypadPhase.prompt;
        _error = _errorText(error);
      });
    }
  }

  Future<void> _start() async {
    if (_isKeypad) {
      setState(() {
        _index = 0;
        _error = null;
        _waitingAck = false;
        _keypadPassed = false;
        _keypadAllPassed = true;
        _resetKeypadResults();
        _keypadPhase = _KeypadPhase.prompt;
      });
      return;
    }
    if (_waitingAck) return;
    final int run = ++_run;
    final bool buzzer = _isBuzzer;
    final bool indexed = _isIndexed;
    final int target = indexed ? _choice.index : 0;
    _stopBuzzerTimer();
    _stopLedBlink();
    _waitingAck = true;
    setState(() {
      _error = null;
      _buzzerElapsed = Duration.zero;
      if (!buzzer && !indexed) _step = _LedStep.running;
    });
    if (!buzzer && !indexed) _startLedBlink();
    try {
      if (DemoBle.enabled) {
        await Future<void>.delayed(const Duration(seconds: 5));
      } else {
        await _process.startEngineeringTest(_test.category, target: target);
      }
      if (!mounted || run != _run) return;
      _waitingAck = false;
      if (buzzer) {
        _soundBuzzer(run);
        return;
      }
      _stopLedBlink();
      setState(() => _step = _LedStep.observation);
    } catch (error) {
      if (!mounted || run != _run) return;
      _stopLedBlink();
      setState(() {
        _waitingAck = false;
        _step = _LedStep.ready;
        _error = _errorText(error);
      });
    }
  }

  void _soundBuzzer(int run) {
    final DateTime started = DateTime.now();
    setState(() {
      _step = _LedStep.running;
      _buzzerElapsed = Duration.zero;
    });
    _buzzerTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || run != _run) {
        timer.cancel();
        return;
      }
      final Duration elapsed = DateTime.now().difference(started);
      if (elapsed >= _buzzerDuration) {
        timer.cancel();
        _buzzerTimer = null;
        setState(() {
          _buzzerElapsed = _buzzerDuration;
          _step = _LedStep.observation;
        });
        return;
      }
      setState(() => _buzzerElapsed = elapsed);
    });
  }

  void _record() {
    setState(() {
      _pickingLedFaults = false;
      _showingIndexedSummary = false;
      _step = _LedStep.recorded;
    });
  }

  void _recordBuzzer(bool passed) {
    setState(() {
      _buzzerPassed = passed;
      _step = _LedStep.recorded;
    });
  }

  void _recordIndexed(bool working) {
    if (_indexedWorking.length != _choices.length) {
      _indexedWorking
        ..clear()
        ..addAll(List<bool>.filled(_choices.length, false));
    }
    _indexedWorking[_index] = working;
    if (_index < _choices.length - 1) {
      setState(() {
        _index++;
        _step = _LedStep.ready;
        _error = null;
      });
      return;
    }
    setState(() => _showingIndexedSummary = true);
  }

  void _resetIndexedSummary() {
    _showingIndexedSummary = false;
    _indexedWorking.clear();
  }

  void _openLedFaults() {
    setState(() {
      _pickingLedFaults = true;
      _ledFaultPage = 0;
    });
  }

  void _toggleLedFault(int index) {
    setState(() {
      if (!_ledFaults.add(index)) {
        _ledFaults.remove(index);
      }
    });
  }

  void _ledFaultBack() {
    if (_ledFaultPage == 0) return;
    setState(() => _ledFaultPage--);
  }

  void _ledFaultNext() {
    if (_ledFaultPage >= _ledFaultPageCount - 1) {
      _record();
      return;
    }
    setState(() => _ledFaultPage++);
  }

  void _resetLedFaults() {
    _pickingLedFaults = false;
    _ledFaultPage = 0;
    _ledFaults.clear();
  }

  void _select(int index) {
    if (index == _selected) return;
    _run++;
    _stopBuzzerTimer();
    _stopKeypadTimer();
    _stopLedBlink();
    if (!DemoBle.enabled) {
      _process.cancelEngineeringTest();
    }
    setState(() {
      _selected = index;
      _step = _LedStep.ready;
      _error = null;
      _waitingAck = false;
      _buzzerElapsed = Duration.zero;
      _buzzerPassed = true;
      _index = 0;
      _keypadPhase = _KeypadPhase.ready;
      _keypadPassed = false;
      _keypadAllPassed = true;
      _resetKeypadResults();
      _resetLedFaults();
      _resetIndexedSummary();
    });
  }

  void _retest() {
    _stopLedBlink();
    setState(() {
      _step = _LedStep.ready;
      _error = null;
      _index = 0;
      _buzzerElapsed = Duration.zero;
      _buzzerPassed = true;
      _keypadPhase = _KeypadPhase.ready;
      _keypadPassed = false;
      _keypadAllPassed = true;
      _resetKeypadResults();
      _resetLedFaults();
      _resetIndexedSummary();
    });
  }

  void _resetKeypadResults() {
    for (var i = 0; i < _keypadResults.length; i++) {
      _keypadResults[i] = null;
    }
  }

  String _errorText(Object error) {
    final String text = error.toString();
    const String prefix = 'Exception: ';
    if (text.startsWith(prefix)) return text.substring(prefix.length);
    return text;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 420,
          child: _TestList(
            tests: _tests,
            selected: _selected,
            onSelect: _select,
          ),
        ),
        const VerticalDivider(
          width: 1,
          thickness: 1,
          color: ColorConstants.borderLight,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 50,
                      height: 50,
                      child: SvgPicture.asset(
                        _test.iconPath,
                        color: ColorConstants.primary,
                      ),
                    ),
                    const SizedBox(width: 18),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _test.label,
                          style: StyleConstants.black18w700Style,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _subtitle,
                          style: StyleConstants.textGray14w400Style,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: Center(child: _centerGraphic)),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.center,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 500),
                            child: _statusCard(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String get _subtitle {
    if (_isBuzzer) return StringConstants.buzzerTestSubtitle;
    if (_isKeypad) return StringConstants.keypadTestSubtitle;
    if (_isRelay) return StringConstants.relayTestSubtitle;
    if (_isSounder) return StringConstants.sounderTestSubtitle;
    return StringConstants.ledTestSubtitle;
  }

  Widget get _centerGraphic {
    if (_isBuzzer) {
      final String path =
          _step == _LedStep.recorded
              ? (_buzzerPassed
                  ? AssetConstants.engModeBuzzerTestPassedIcon
                  : AssetConstants.engModeBuzzerTestFailedIcon)
              : AssetConstants.engModeBuzzerTestMainIcon;
      return SvgPicture.asset(path, width: 500);
    }
    if (_isRelay) return const _RelayMark();
    if (_isSounder) return const _SounderMark();
    if (_isKeypad) {
      return Center(
        child: _KeypadPanelGraphic(
          results: _keypadResults,
          currentIndex: _index,
          phase: _keypadPhase,
        ),
      );
    }
    return Image.asset(
      _step == _LedStep.running && _ledLit
          ? AssetConstants.engModeLedTestPanelActive
          : AssetConstants.engModeLedTestPanelInactive,
      width: 700,
      height: 700,
    );
  }

  Widget _statusCard() {
    if (_isKeypad) return _keypadCard();
    if (_isIndexed) {
      final String hint =
          _isSounder
              ? StringConstants.sounderStartHint
              : StringConstants.relayStartHint;
      final String warning =
          _isSounder
              ? StringConstants.sounderFactoryOnly
              : StringConstants.relayFactoryOnly;
      return switch (_step) {
        _LedStep.ready || _LedStep.running => _ReadyCard(
          error: _error,
          startLabel: _choice.startLabel,
          hint: hint,
          warning: warning,
          onStart: _waitingAck || _step == _LedStep.running ? null : _start,
        ),
        _LedStep.observation =>
          _showingIndexedSummary
              ? _IndexedSummaryCard(
                iconPath:
                    _isSounder
                        ? AssetConstants.engModeSounderTestObservationIcon
                        : _test.iconPath,
                title:
                    _isSounder
                        ? StringConstants.sounder3Observation
                        : StringConstants.relayTestObservations,
                names:
                    _isSounder
                        ? const <String>['SOUNDER 1', 'SOUNDER 2', 'SOUNDER 3']
                        : const <String>[
                          'FIRE RELAY',
                          'FAULT RELAY',
                          'RELAY 1',
                          'RELAY 2',
                          'RELAY 3',
                        ],
                working: _indexedWorking,
                onOk: _record,
              )
              : _ObservationCard(
                iconPath:
                    _isSounder
                        ? AssetConstants.engModeSounderTestObservationIcon
                        : _test.iconPath,
                title: _choice.observationTitle,
                onAnswer: () => _recordIndexed(true),
                onNotWorking: () => _recordIndexed(false),
              ),
        _LedStep.recorded => _RecordedCard(
          message: 'The ${_test.label} observation was recorded.',
          onRetest: _retest,
        ),
      };
    }
    if (_isBuzzer) {
      return switch (_step) {
        _LedStep.ready => _ReadyCard(
          error: _error,
          startLabel: 'Start ${_test.label}',
          hint: StringConstants.buzzerStartHint,
          onStart: _waitingAck ? null : _start,
        ),
        _LedStep.running => _BuzzerRunningCard(elapsed: _buzzerElapsed),
        _LedStep.observation => _ObservationCard(
          iconPath: AssetConstants.engModeBuzzerTestIcon,
          title: '${_test.label} Observation',
          onAnswer: () => _recordBuzzer(true),
          onNotWorking: () => _recordBuzzer(false),
        ),
        _LedStep.recorded => _KeypadOutcomeCard(
          passed: _buzzerPassed,
          passedMessage: StringConstants.buzzerWorking,
          failedMessage: StringConstants.buzzerNotWorking,
          onRetest: _retest,
        ),
      };
    }
    return switch (_step) {
      _LedStep.ready => _ReadyCard(
        error: _error,
        startLabel: 'Start ${_test.label}',
        onStart: _start,
      ),
      _LedStep.running => _RunningCard(label: _test.label),
      _LedStep.observation =>
        _pickingLedFaults
            ? _LedFaultCard(
              names: _ledNames,
              faults: _ledFaults,
              page: _ledFaultPage,
              pageSize: _ledFaultPageSize,
              pageCount: _ledFaultPageCount,
              onToggle: _toggleLedFault,
              onBack: _ledFaultBack,
              onNext: _ledFaultNext,
            )
            : _ObservationCard(
              iconPath: AssetConstants.engModeLedTestTestingIcon,
              title: StringConstants.ledTestObservation,
              onAnswer: _record,
              onNotWorking: _openLedFaults,
            ),
      _LedStep.recorded => _RecordedCard(
        message: 'All the LED indicators observation got recorded.',
        onRetest: _retest,
      ),
    };
  }

  Widget _keypadCard() {
    final _KeypadButton button = _keypadButton;
    return switch (_keypadPhase) {
      _KeypadPhase.ready => _ReadyCard(
        error: _error,
        startLabel: StringConstants.startKeypadTest,
        hint: StringConstants.keypadStartHint,
        onStart: _waitingAck ? null : _start,
      ),
      _KeypadPhase.prompt => _KeypadPromptCard(
        button: button,
        step: _index + 1,
        total: _keypadButtons.length,
        error: _error,
        onPress: _waitingAck ? null : _sendKeypadStep,
      ),
      _KeypadPhase.result => _KeypadResultCard(
        button: button,
        passed: _keypadPassed,
        showNext: _index < _keypadButtons.length - 1,
      ),
      _KeypadPhase.done => _KeypadOutcomeCard(
        passed: _keypadAllPassed,
        passedMessage: StringConstants.keypadAllButtonsWorking,
        failedMessage: StringConstants.keypadSomeButtonsFailed,
        onRetest: _retest,
      ),
    };
  }
}

class _TestList extends StatelessWidget {
  const _TestList({
    required this.tests,
    required this.selected,
    required this.onSelect,
  });

  final List<_EngineeringTestChoice> tests;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            StringConstants.componentsTests,
            style: StyleConstants.black18w700Style,
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < tests.length; i++)
            _TestTile(
              iconPath: tests[i].iconPath,
              label: tests[i].label,
              selected: i == selected,
              onTap: () => onSelect(i),
            ),
        ],
      ),
    );
  }
}

class _TestTile extends StatelessWidget {
  const _TestTile({
    required this.iconPath,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String iconPath;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final Color color =
        selected ? ColorConstants.primary : ColorConstants.textDark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Material(
        color: selected ? const Color(0xFFFDE8EA) : const Color(0xFFF4F4F5),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color:
                    selected ? ColorConstants.primary : const Color(0xFFE4E4E7),
              ),
            ),
            child: Row(
              children: [
                SvgPicture.asset(iconPath, color: color),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: StyleConstants.black16w600Style.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EngineeringTestChoice {
  const _EngineeringTestChoice(this.label, this.iconPath, this.category);

  final String label;
  final String iconPath;
  final int category;
}

class _IndexedChoice {
  const _IndexedChoice(this.index, this.startLabel, this.observationTitle);

  final int index;
  final String startLabel;
  final String observationTitle;
}

class _ReadyCard extends StatelessWidget {
  const _ReadyCard({
    required this.error,
    required this.startLabel,
    required this.onStart,
    this.hint = 'Start the test to activate the panel indicator LEDs.',
    this.warning,
  });

  final String? error;
  final String startLabel;
  final String hint;
  final String? warning;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SvgPicture.asset(
                      AssetConstants.engModeTestStartIcon,
                      color: ColorConstants.primary,
                    ),
                    const SizedBox(width: 16),
                    Text(
                      StringConstants.readyToStart,
                      style: StyleConstants.black16w600Style.copyWith(
                        fontSize: 24,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(hint, style: StyleConstants.textGray16w400Style),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: StyleConstants.primary14w500Style),
                ],
                if (warning != null) ...[
                  const SizedBox(height: 40),
                  Center(
                    child: SvgPicture.asset(
                      AssetConstants.engModeWarningIcon,
                      width: 110,
                      height: 110,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    warning!,
                    textAlign: TextAlign.center,
                    style: StyleConstants.black16w600Style.copyWith(
                      fontSize: 24,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Spacer(),
          const Divider(color: ColorConstants.borderMedium, height: 1),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onStart,
            style: FilledButton.styleFrom(
              backgroundColor: ColorConstants.primary,
              padding: const EdgeInsets.symmetric(vertical: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: const Icon(
              Icons.play_arrow,
              color: ColorConstants.white,
              size: 36,
            ),
            label: Text(
              startLabel,
              style: StyleConstants.white14w600Style.copyWith(fontSize: 24),
            ),
          ),
        ],
      ),
    );
  }
}

class _RunningCard extends StatelessWidget {
  const _RunningCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SvgPicture.asset(
                  AssetConstants.engModeLedTestTestingIcon,
                  color: ColorConstants.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  StringConstants.testingIndicators,
                  style: StyleConstants.black16w600Style.copyWith(fontSize: 24),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Running LED sequence on the panel....',
              style: StyleConstants.textGray16w400Style,
            ),
            const SizedBox(height: 24),
            LinearProgressIndicator(
              color: ColorConstants.primary,
              backgroundColor: ColorConstants.surfaceMuted,
              minHeight: 24,
              borderRadius: BorderRadius.circular(16),
            ),
          ],
        ),
      ),
    );
  }
}

class _ObservationCard extends StatelessWidget {
  const _ObservationCard({
    required this.iconPath,
    required this.title,
    required this.onAnswer,
    this.onNotWorking,
  });

  final String iconPath;
  final String title;
  final VoidCallback onAnswer;
  final VoidCallback? onNotWorking;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SvgPicture.asset(
                      iconPath,
                      width: 32,
                      height: 32,
                      color: ColorConstants.primary,
                    ),
                    const SizedBox(width: 16),
                    Text(
                      title,
                      style: StyleConstants.black16w600Style.copyWith(
                        fontSize: 24,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Align(
              alignment: Alignment.center,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _AnswerButton(
                    label: StringConstants.ledWorking,
                    color: ColorConstants.success,
                    fill: ColorConstants.accessLevel3Fill,
                    onPressed: onAnswer,
                  ),
                  const SizedBox(height: 24),
                  _AnswerButton(
                    label: StringConstants.ledNotWorking,
                    color: ColorConstants.primary,
                    fill: const Color(0xFFFDE9EA),
                    onPressed: onNotWorking ?? onAnswer,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IndexedSummaryCard extends StatelessWidget {
  const _IndexedSummaryCard({
    required this.iconPath,
    required this.title,
    required this.names,
    required this.working,
    required this.onOk,
  });

  final String iconPath;
  final String title;
  final List<String> names;
  final List<bool> working;
  final VoidCallback onOk;

  static const double _statusWidth = 110;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 500,
      child: _CardShell(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SvgPicture.asset(
                    iconPath,
                    width: 32,
                    height: 32,
                    color: ColorConstants.primary,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: StyleConstants.black16w600Style.copyWith(
                            fontSize: 24,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          StringConstants.ledObservationHint,
                          style: StyleConstants.textGray14w400Style,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            StringConstants.ledComponents,
                            style: StyleConstants.textGray14w400Style,
                          ),
                        ),
                        SizedBox(
                          width: _statusWidth,
                          child: Text(
                            StringConstants.observationStatus,
                            textAlign: TextAlign.left,
                            style: StyleConstants.textGray14w400Style,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Divider(
                      color: ColorConstants.borderMedium,
                      height: 1,
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: names.length,
                        separatorBuilder:
                            (BuildContext context, int index) => const Divider(
                              color: ColorConstants.borderMedium,
                              height: 1,
                            ),
                        itemBuilder: (BuildContext context, int index) {
                          final bool passed =
                              index < working.length && working[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    names[index],
                                    style: StyleConstants.black16w700Style
                                        .copyWith(fontSize: 14),
                                  ),
                                ),
                                SizedBox(
                                  width: _statusWidth,
                                  child: Text(
                                    passed
                                        ? StringConstants.observationWorking
                                        : StringConstants.observationNotWorking,
                                    textAlign: TextAlign.left,
                                    style: StyleConstants.black16w600Style
                                        .copyWith(
                                          fontSize: 14,
                                          color:
                                              passed
                                                  ? ColorConstants.success
                                                  : ColorConstants.primary,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _LedFaultNavButton(
                    label: StringConstants.back,
                    icon: Icons.arrow_back,
                    iconAfter: false,
                    onPressed: () {},
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: onOk,
                    style: FilledButton.styleFrom(
                      backgroundColor: ColorConstants.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 18,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      StringConstants.ok2,
                      style: StyleConstants.white14w600Style.copyWith(
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LedFaultCard extends StatelessWidget {
  const _LedFaultCard({
    required this.names,
    required this.faults,
    required this.page,
    required this.pageSize,
    required this.pageCount,
    required this.onToggle,
    required this.onBack,
    required this.onNext,
  });

  final List<String> names;
  final Set<int> faults;
  final int page;
  final int pageSize;
  final int pageCount;
  final ValueChanged<int> onToggle;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final int start = page * pageSize;
    final int end = (start + pageSize).clamp(0, names.length);
    final bool lastPage = page >= pageCount - 1;
    return SizedBox(
      height: 500,
      child: _CardShell(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SvgPicture.asset(
                    AssetConstants.engModeLedTestTestingIcon,
                    width: 32,
                    height: 32,
                    color: ColorConstants.primary,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          StringConstants.ledTestObservation,
                          style: StyleConstants.black16w600Style.copyWith(
                            fontSize: 24,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          StringConstants.ledObservationHint,
                          style: StyleConstants.textGray14w400Style,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(color: ColorConstants.borderMedium, height: 1),
              const SizedBox(height: 8),
              Expanded(
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                StringConstants.ledComponents,
                                style: StyleConstants.textGray14w400Style,
                              ),
                            ),
                            SizedBox(
                              width: _LedFaultRow.notWorkingWidth,
                              child: Text(
                                StringConstants.ledNotWorkingColumn,
                                textAlign: TextAlign.center,
                                style: StyleConstants.textGray14w400Style,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: ListView.builder(
                            itemCount: end - start,
                            itemBuilder: (BuildContext context, int offset) {
                              final int index = start + offset;
                              return _LedFaultRow(
                                label: names[index],
                                selected: faults.contains(index),
                                onTap: () => onToggle(index),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const Positioned(
                      top: 0,
                      bottom: 0,
                      right: _LedFaultRow.notWorkingWidth,
                      child: Padding(
                        padding: EdgeInsets.only(right: 16),
                        child: VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: ColorConstants.borderMedium,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (page > 0)
                    _LedFaultNavButton(
                      label: StringConstants.back,
                      icon: Icons.arrow_back,
                      iconAfter: false,
                      onPressed: onBack,
                    ),
                  const Spacer(),
                  if (lastPage)
                    FilledButton(
                      onPressed: onNext,
                      style: FilledButton.styleFrom(
                        backgroundColor: ColorConstants.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 18,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        StringConstants.ok2,
                        style: StyleConstants.white14w600Style.copyWith(
                          fontSize: 16,
                        ),
                      ),
                    )
                  else
                    _LedFaultNavButton(
                      label: StringConstants.next,
                      icon: Icons.arrow_forward,
                      iconAfter: true,
                      onPressed: onNext,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LedFaultRow extends StatelessWidget {
  const _LedFaultRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const double notWorkingWidth = 104;

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label.toUpperCase(),
                style: StyleConstants.black16w700Style.copyWith(fontSize: 14),
              ),
            ),
            SizedBox(
              width: notWorkingWidth,
              child: Center(
                child: Checkbox(
                  value: selected,
                  onChanged: (_) => onTap(),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  activeColor: ColorConstants.primary,
                  side: const BorderSide(color: Color(0xFFBDBDBD), width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LedFaultNavButton extends StatelessWidget {
  const _LedFaultNavButton({
    required this.label,
    required this.icon,
    required this.iconAfter,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool iconAfter;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Widget iconWidget = Icon(
      icon,
      size: 18,
      color: ColorConstants.textDark,
    );
    final Widget labelWidget = Text(
      label,
      style: StyleConstants.black16w600Style.copyWith(fontSize: 16),
    );
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: ColorConstants.textDark,
        side: const BorderSide(color: ColorConstants.textDark),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children:
            iconAfter
                ? <Widget>[labelWidget, const SizedBox(width: 8), iconWidget]
                : <Widget>[iconWidget, const SizedBox(width: 8), labelWidget],
      ),
    );
  }
}

class _KeypadOutcomeCard extends StatelessWidget {
  const _KeypadOutcomeCard({
    required this.passed,
    required this.passedMessage,
    required this.failedMessage,
    required this.onRetest,
  });

  final bool passed;
  final String passedMessage;
  final String failedMessage;
  final VoidCallback onRetest;

  @override
  Widget build(BuildContext context) {
    final Color accent =
        passed ? ColorConstants.success : ColorConstants.primary;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: passed ? const Color(0xFFEFFFEF) : const Color(0xFFFDE9EA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            Center(
              child: Container(
                width: 96,
                height: 96,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    passed ? Icons.check : Icons.close,
                    color: ColorConstants.white,
                    size: 36,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              passed
                  ? StringConstants.keypadTestPassed
                  : StringConstants.keypadTestFailed,
              textAlign: TextAlign.center,
              style: StyleConstants.black16w700Style.copyWith(
                color: accent,
                fontSize: 24,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              passed ? passedMessage : failedMessage,
              textAlign: TextAlign.center,
              style: StyleConstants.textGray16w400Style.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            const Divider(color: ColorConstants.borderMedium, height: 1),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetest,
              style: FilledButton.styleFrom(
                backgroundColor: ColorConstants.primary,
                padding: const EdgeInsets.symmetric(vertical: 24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: SvgPicture.asset(
                AssetConstants.engModeRetestIcon,
                color: ColorConstants.white,
              ),
              label: Text(
                StringConstants.retest,
                style: StyleConstants.white14w600Style.copyWith(fontSize: 24),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordedCard extends StatelessWidget {
  const _RecordedCard({required this.message, required this.onRetest});

  final String message;
  final VoidCallback onRetest;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFEFFFEF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorConstants.success),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Lottie.asset(
              AssetConstants.firmwareUpgradeSuccessJson,
              height: 180,
              repeat: false,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 12),
            Text(
              StringConstants.observationSaved,
              textAlign: TextAlign.center,
              style: StyleConstants.black16w700Style.copyWith(
                color: ColorConstants.success,
                fontSize: 24,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: StyleConstants.textGray16w400Style.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            const Divider(color: ColorConstants.borderMedium, height: 1),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetest,
              style: FilledButton.styleFrom(
                backgroundColor: ColorConstants.primary,
                padding: const EdgeInsets.symmetric(vertical: 24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: SvgPicture.asset(
                AssetConstants.engModeRetestIcon,
                color: ColorConstants.white,
              ),
              label: Text(
                StringConstants.retest,
                style: StyleConstants.white14w600Style.copyWith(fontSize: 24),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.label,
    required this.color,
    required this.fill,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final Color fill;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: color,
        side: BorderSide(color: color),
        padding: const EdgeInsets.symmetric(vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(
        label,
        style: StyleConstants.black16w600Style.copyWith(
          color: color,
          fontSize: 24,
        ),
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorConstants.borderMedium),
      ),
      child: child,
    );
  }
}

class _BuzzerRunningCard extends StatelessWidget {
  const _BuzzerRunningCard({required this.elapsed});

  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    final double progress = (elapsed.inMilliseconds /
            _WindowsComponentTestsViewState._buzzerDuration.inMilliseconds)
        .clamp(0.0, 1.0);
    return _CardShell(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SvgPicture.asset(
                  AssetConstants.engModeBuzzerTestIcon,
                  width: 32,
                  height: 32,
                  color: ColorConstants.primary,
                ),
                const SizedBox(width: 16),
                Text(
                  StringConstants.buzzerTesting,
                  style: StyleConstants.black16w600Style.copyWith(fontSize: 24),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              StringConstants.buzzerSounding,
              style: StyleConstants.textGray14w400Style,
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: ColorConstants.primary,
                backgroundColor: ColorConstants.surfaceMuted,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _clock(elapsed),
                  style: StyleConstants.textGray14w400Style,
                ),
                Text(
                  _clock(_WindowsComponentTestsViewState._buzzerDuration),
                  style: StyleConstants.textGray14w400Style,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _clock(Duration value) {
    final int seconds = value.inSeconds.clamp(0, 5);
    return '00:${seconds.toString().padLeft(2, '0')}';
  }
}

class _BuzzerMark extends StatelessWidget {
  const _BuzzerMark();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(AssetConstants.engModeBuzzerTestMainIcon);
  }
}

class _RelayMark extends StatelessWidget {
  const _RelayMark();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      AssetConstants.engModeRelayTestMainIcon,
      width: 280,
      height: 280,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          AssetConstants.panelIconImage,
          height: 150,
          fit: BoxFit.contain,
        ),
        Container(width: 56, height: 3, color: ColorConstants.primary),
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: ColorConstants.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ColorConstants.primary, width: 2),
          ),
          child: const CustomPaint(painter: _RelaySwitchPainter()),
        ),
      ],
    );
  }
}

class _RelaySwitchPainter extends CustomPainter {
  const _RelaySwitchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint =
        Paint()
          ..color = const Color(0xFF2B2B2B)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
    final Offset left = Offset(size.width * 0.28, size.height * 0.62);
    final Offset right = Offset(size.width * 0.72, size.height * 0.62);
    canvas.drawCircle(left, 5, paint);
    canvas.drawCircle(right, 5, paint);
    canvas.drawLine(left, Offset(size.width * 0.62, size.height * 0.32), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SounderMark extends StatelessWidget {
  const _SounderMark();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      AssetConstants.engModeSounderTestMainIcon,
      width: 280,
      height: 280,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          AssetConstants.panelIconImage,
          height: 150,
          fit: BoxFit.contain,
        ),
        Container(width: 56, height: 3, color: ColorConstants.primary),
        Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ColorConstants.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ColorConstants.primary, width: 2),
          ),
          child: const Icon(
            Icons.volume_up,
            size: 32,
            color: Color(0xFF2B2B2B),
          ),
        ),
      ],
    );
  }
}

class _KeypadPanelGraphic extends StatelessWidget {
  const _KeypadPanelGraphic({
    required this.results,
    required this.currentIndex,
    required this.phase,
  });

  final List<bool?> results;
  final int currentIndex;
  final _KeypadPhase phase;

  static const double _imageWidth = 2898;
  static const double _imageHeight = 1764;

  // Button boxes measured on eng_mode_led_test_panel_inactive.png.
  static const List<Rect> _buttons = <Rect>[
    Rect.fromLTWH(392, 540, 168, 166),
    Rect.fromLTWH(755, 540, 168, 166),
    Rect.fromLTWH(1101, 540, 168, 166),
    Rect.fromLTWH(1367, 540, 168, 166),
    Rect.fromLTWH(1633, 540, 168, 166),
    Rect.fromLTWH(1900, 540, 168, 166),
    Rect.fromLTWH(2164, 540, 166, 166),
    Rect.fromLTWH(1294, 1120, 310, 182),
  ];

  Color? _markColor(int index) {
    if (phase == _KeypadPhase.ready) return null;
    final bool? result = index < results.length ? results[index] : null;
    if (result == true) return ColorConstants.success;
    if (result == false) return ColorConstants.primary;
    final bool asking = phase == _KeypadPhase.prompt && index == currentIndex;
    if (asking) return ColorConstants.primary;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 700,
      child: AspectRatio(
        aspectRatio: _imageWidth / _imageHeight,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  AssetConstants.engModeLedTestPanelInactive,
                  fit: BoxFit.fill,
                ),
                for (var i = 0; i < _buttons.length; i++)
                  if (_markColor(i) != null)
                    Positioned(
                      left:
                          _buttons[i].left / _imageWidth * constraints.maxWidth,
                      top:
                          _buttons[i].top /
                          _imageHeight *
                          constraints.maxHeight,
                      width:
                          _buttons[i].width /
                          _imageWidth *
                          constraints.maxWidth,
                      height:
                          _buttons[i].height /
                          _imageHeight *
                          constraints.maxHeight,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: _markColor(i)!.withValues(alpha: 0.30),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _markColor(i)!, width: 2),
                          ),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _KeypadButton {
  const _KeypadButton(
    this.index,
    this.prompt,
    this.working,
    this.iconPath,
    this.percent, {
    this.iconColor,
  });

  final int index;
  final String prompt;
  final String working;
  final String iconPath;
  final int percent;
  final Color? iconColor;

  String get notWorking => working.replaceFirst(' Working', ' Not Working');

  bool get keepIconColors => index == BleConstants.engineeringKeypad.extRelease;
}

class _KeypadPromptCard extends StatelessWidget {
  const _KeypadPromptCard({
    required this.button,
    required this.step,
    required this.total,
    required this.error,
    required this.onPress,
  });

  final _KeypadButton button;
  final int step;
  final int total;
  final String? error;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SvgPicture.asset(
                  AssetConstants.engModeKeypadTestIcon,
                  color: ColorConstants.primary,
                ),
                const SizedBox(width: 16),
                Text(
                  StringConstants.keypadInProgress,
                  style: StyleConstants.black16w600Style.copyWith(fontSize: 24),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              StringConstants.keypadPressHighlighted,
              style: StyleConstants.textGray14w400Style,
            ),
            const SizedBox(height: 16),
            _KeypadChip(
              iconPath: button.iconPath,
              iconColor:
                  button.keepIconColors
                      ? null
                      : button.iconColor ?? ColorConstants.primary,
              label: button.prompt,
              color: ColorConstants.primary,
              fill: const Color(0xFFFDE8EA),
              onPressed: onPress,
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(error!, style: StyleConstants.primary14w500Style),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Step $step of $total',
                  style: StyleConstants.black14w500Style,
                ),
                const Spacer(),
                Text(
                  '${button.percent}%',
                  style: StyleConstants.textGray14w400Style,
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: button.percent / 100,
                color: ColorConstants.primary,
                backgroundColor: ColorConstants.surfaceMuted,
                minHeight: 24,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeypadResultCard extends StatelessWidget {
  const _KeypadResultCard({
    required this.button,
    required this.passed,
    required this.showNext,
  });

  final _KeypadButton button;
  final bool passed;
  final bool showNext;

  @override
  Widget build(BuildContext context) {
    final Color color =
        passed ? ColorConstants.successDark : ColorConstants.primary;
    final Color fill =
        passed
            ? ColorConstants.successBackgroundLight
            : const Color(0xFFFDE8EA);
    return _CardShell(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SvgPicture.asset(
                  AssetConstants.engModeKeypadTestIcon,
                  color: ColorConstants.primary,
                ),
                const SizedBox(width: 16),
                Text(
                  StringConstants.keypadInProgress,
                  style: StyleConstants.black16w600Style.copyWith(fontSize: 24),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              StringConstants.keypadPressHighlighted,
              style: StyleConstants.textGray14w400Style,
            ),
            const SizedBox(height: 16),
            _KeypadChip(
              iconPath: button.iconPath,
              iconColor:
                  button.keepIconColors
                      ? null
                      : passed
                      ? color
                      : (button.iconColor ?? color),
              label: passed ? button.working : button.notWorking,
              color: color,
              fill: fill,
            ),
            if (showNext) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.refresh, size: 16, color: ColorConstants.textGray),
                  const SizedBox(width: 6),
                  Text(
                    StringConstants.keypadMovingNext,
                    style: StyleConstants.textGray14w400Style,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KeypadChip extends StatelessWidget {
  const _KeypadChip({
    required this.iconPath,
    required this.label,
    required this.color,
    required this.fill,
    this.iconColor,
    this.onPressed,
  });

  final String iconPath;
  final Color? iconColor;
  final String label;
  final Color color;
  final Color fill;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(
                iconPath,
                colorFilter:
                    iconColor == null
                        ? null
                        : ColorFilter.mode(iconColor!, BlendMode.srcIn),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: StyleConstants.black16w600Style.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
