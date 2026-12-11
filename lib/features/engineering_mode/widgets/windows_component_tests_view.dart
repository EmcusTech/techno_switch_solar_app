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

enum _LedStep { ready, running, observation, recorded }

/// Component tests opened from Engineering Mode.
class WindowsComponentTestsView extends StatefulWidget {
  const WindowsComponentTestsView({
    super.key,
    required this.controller,
    required this.onBack,
  });

  final ProjectDashboardController controller;
  final VoidCallback onBack;

  @override
  State<WindowsComponentTestsView> createState() =>
      _WindowsComponentTestsViewState();
}

class _WindowsComponentTestsViewState extends State<WindowsComponentTestsView> {
  static final List<_EngineeringTestChoice> _tests = [
    _EngineeringTestChoice(
      StringConstants.ledTest,
      Icons.lightbulb_outline,
      BleConstants.engineeringTest.led,
    ),
    _EngineeringTestChoice(
      StringConstants.keypadTest,
      Icons.dialpad,
      BleConstants.engineeringTest.keypad,
    ),
    _EngineeringTestChoice(
      StringConstants.buzzerTest,
      Icons.volume_up_outlined,
      BleConstants.engineeringTest.buzzer,
    ),
    _EngineeringTestChoice(
      StringConstants.relayTest,
      Icons.show_chart,
      BleConstants.engineeringTest.relay,
    ),
    _EngineeringTestChoice(
      StringConstants.sounderTest,
      Icons.campaign_outlined,
      BleConstants.engineeringTest.sounder,
    ),
  ];

  _LedStep _step = _LedStep.ready;
  String? _error;
  int _run = 0;
  int _selected = 0;
  int _index = 0;
  Duration _buzzerElapsed = Duration.zero;
  Timer? _buzzerTimer;
  bool _waitingAck = false;

  static const Duration _buzzerDuration = Duration(seconds: 5);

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

  _EngineeringTestChoice get _test => _tests[_selected];

  bool get _isBuzzer => _test.category == BleConstants.engineeringTest.buzzer;

  bool get _isRelay => _test.category == BleConstants.engineeringTest.relay;

  bool get _isSounder => _test.category == BleConstants.engineeringTest.sounder;

  bool get _isIndexed => _isRelay || _isSounder;

  List<_IndexedChoice> get _choices => _isSounder ? _sounders : _relays;

  _IndexedChoice get _choice => _choices[_index];

  BleProcess get _process => widget.controller.bleController.bleProcess;

  @override
  void dispose() {
    _run++;
    _stopBuzzerTimer();
    if (!DemoBle.enabled) {
      _process.cancelEngineeringTest();
    }
    super.dispose();
  }

  void _stopBuzzerTimer() {
    _buzzerTimer?.cancel();
    _buzzerTimer = null;
  }

  Future<void> _start() async {
    if (_waitingAck) return;
    final int run = ++_run;
    final bool buzzer = _isBuzzer;
    final bool indexed = _isIndexed;
    final int target = indexed ? _choice.index : 0;
    _stopBuzzerTimer();
    _waitingAck = true;
    setState(() {
      _error = null;
      _buzzerElapsed = Duration.zero;
      if (!buzzer && !indexed) _step = _LedStep.running;
    });
    try {
      if (DemoBle.enabled) {
        await Future<void>.delayed(const Duration(milliseconds: 800));
      } else {
        await _process.startEngineeringTest(_test.category, target: target);
      }
      if (!mounted || run != _run) return;
      _waitingAck = false;
      if (buzzer) {
        _soundBuzzer(run);
        return;
      }
      setState(() => _step = _LedStep.observation);
    } catch (error) {
      if (!mounted || run != _run) return;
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
    if (_isIndexed && _index < _choices.length - 1) {
      setState(() {
        _index++;
        _step = _LedStep.ready;
        _error = null;
      });
      return;
    }
    setState(() => _step = _LedStep.recorded);
  }

  void _select(int index) {
    if (index == _selected) return;
    _run++;
    _stopBuzzerTimer();
    if (!DemoBle.enabled) {
      _process.cancelEngineeringTest();
    }
    setState(() {
      _selected = index;
      _step = _LedStep.ready;
      _error = null;
      _waitingAck = false;
      _buzzerElapsed = Duration.zero;
      _index = 0;
    });
  }

  void _retest() {
    setState(() {
      _step = _LedStep.ready;
      _error = null;
      _index = 0;
    });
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
          width: 280,
          child: _TestList(
            tests: _tests,
            selected: _selected,
            onBack: widget.onBack,
            onSelect: _select,
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1, color: ColorConstants.borderLight),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(_test.icon, color: ColorConstants.primary, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      _test.label,
                      style: StyleConstants.black18w700Style,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _subtitle,
                  style: StyleConstants.textGray14w400Style,
                ),
                const SizedBox(height: 28),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Center(
                          child: _centerGraphic,
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(flex: 2, child: _statusCard()),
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
    if (_isRelay) return StringConstants.relayTestSubtitle;
    if (_isSounder) return StringConstants.sounderTestSubtitle;
    return StringConstants.ledTestSubtitle;
  }

  Widget get _centerGraphic {
    if (_isBuzzer) return const _BuzzerMark();
    if (_isRelay) return const _RelayMark();
    if (_isSounder) return const _SounderMark();
    return Image.asset(
      AssetConstants.panelIconImage,
      height: 220,
      fit: BoxFit.contain,
    );
  }

  Widget _statusCard() {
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
        _LedStep.observation => _ObservationCard(
          icon: _isSounder ? Icons.volume_up_outlined : _test.icon,
          title: _choice.observationTitle,
          onAnswer: _record,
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
          icon: Icons.volume_up_outlined,
          title: '${_test.label} Observation',
          onAnswer: _record,
        ),
        _LedStep.recorded => _RecordedCard(
          message: 'The ${_test.label} observation was recorded.',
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
      _LedStep.observation => _ObservationCard(
        icon: Icons.lightbulb_outline,
        title: '${_test.label} Observation',
        onAnswer: _record,
      ),
      _LedStep.recorded => _RecordedCard(
        message: 'The ${_test.label} observation was recorded.',
        onRetest: _retest,
      ),
    };
  }
}

class _TestList extends StatelessWidget {
  const _TestList({
    required this.tests,
    required this.selected,
    required this.onBack,
    required this.onSelect,
  });

  final List<_EngineeringTestChoice> tests;
  final int selected;
  final VoidCallback onBack;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back, size: 20),
              ),
              Expanded(
                child: Text(
                  StringConstants.componentsTests,
                  style: StyleConstants.black18w700Style,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < tests.length; i++)
            _TestTile(
              icon: tests[i].icon,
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
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? ColorConstants.primary : ColorConstants.textDark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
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
                color: selected ? ColorConstants.primary : const Color(0xFFE4E4E7),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: color),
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
  const _EngineeringTestChoice(this.label, this.icon, this.category);

  final String label;
  final IconData icon;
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
    this.hint = 'Start the test on the panel.',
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
          const Row(
            children: [
              Icon(Icons.play_circle_outline, color: ColorConstants.primary),
              SizedBox(width: 8),
              Text(StringConstants.readyToStart, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          Text(hint, style: StyleConstants.textGray14w400Style),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(error!, style: StyleConstants.primary14w500Style),
          ],
          if (warning != null) ...[
            const SizedBox(height: 20),
            const Center(
              child: Icon(
                Icons.warning_amber_rounded,
                color: ColorConstants.warningAmber,
                size: 36,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              warning!,
              textAlign: TextAlign.center,
              style: StyleConstants.black16w600Style,
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onStart,
            style: FilledButton.styleFrom(
              backgroundColor: ColorConstants.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.play_arrow, color: ColorConstants.white),
            label: Text(startLabel, style: StyleConstants.white14w600Style),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_outline, color: ColorConstants.primary),
              const SizedBox(width: 8),
              Text(
                StringConstants.testingIndicators,
                style: StyleConstants.black16w700Style,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Running $label on the panel....',
            style: StyleConstants.textGray14w400Style,
          ),
          const SizedBox(height: 16),
          const LinearProgressIndicator(
            color: ColorConstants.primary,
            backgroundColor: ColorConstants.surfaceMuted,
          ),
        ],
      ),
    );
  }
}

class _ObservationCard extends StatelessWidget {
  const _ObservationCard({
    required this.icon,
    required this.title,
    required this.onAnswer,
  });

  final IconData icon;
  final String title;
  final VoidCallback onAnswer;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: ColorConstants.primary),
              const SizedBox(width: 8),
              Text(title, style: StyleConstants.black16w700Style),
            ],
          ),
          const SizedBox(height: 16),
          _AnswerButton(
            label: StringConstants.ledWorking,
            color: ColorConstants.successDark,
            fill: ColorConstants.successBackgroundLight,
            onPressed: onAnswer,
          ),
          const SizedBox(height: 10),
          _AnswerButton(
            label: StringConstants.ledNotWorking,
            color: ColorConstants.primary,
            fill: const Color(0xFFFDE8EA),
            onPressed: onAnswer,
          ),
        ],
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
        color: const Color(0xFFF3FBF4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD7F0DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.check_circle, color: ColorConstants.success, size: 42),
          const SizedBox(height: 12),
          Text(
            StringConstants.observationSaved,
            textAlign: TextAlign.center,
            style: StyleConstants.black16w700Style.copyWith(
              color: ColorConstants.successDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: StyleConstants.textGray14w400Style,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetest,
            style: FilledButton.styleFrom(
              backgroundColor: ColorConstants.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.refresh, color: ColorConstants.white),
            label: Text(StringConstants.retest, style: StyleConstants.white14w600Style),
          ),
        ],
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
        side: BorderSide(color: color.withValues(alpha: 0.35)),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label, style: StyleConstants.black16w600Style.copyWith(color: color)),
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
    final double progress =
        (elapsed.inMilliseconds / _WindowsComponentTestsViewState._buzzerDuration.inMilliseconds)
            .clamp(0.0, 1.0);
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.volume_up_outlined, color: ColorConstants.primary),
              const SizedBox(width: 8),
              Text(
                StringConstants.buzzerTesting,
                style: StyleConstants.black16w700Style,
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
              Text(_clock(elapsed), style: StyleConstants.textGray14w400Style),
              Text(
                _clock(_WindowsComponentTestsViewState._buzzerDuration),
                style: StyleConstants.textGray14w400Style,
              ),
            ],
          ),
        ],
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
    return const SizedBox(
      width: 220,
      height: 180,
      child: CustomPaint(
        painter: _BuzzerWavePainter(),
        child: Center(
          child: Icon(Icons.volume_up, size: 88, color: Color(0xFF3A3A3A)),
        ),
      ),
    );
  }
}

class _BuzzerWavePainter extends CustomPainter {
  const _BuzzerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint =
        Paint()
          ..color = const Color(0xFFB9B9B9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
    final Offset center = Offset(size.width / 2, size.height / 2);
    for (var i = 1; i <= 3; i++) {
      final double radius = 28.0 + i * 18;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 3,
        pi / 2.2,
        false,
        paint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        pi + pi / 6,
        pi / 2.2,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RelayMark extends StatelessWidget {
  const _RelayMark();

  @override
  Widget build(BuildContext context) {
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
          child: const Icon(Icons.volume_up, size: 32, color: Color(0xFF2B2B2B)),
        ),
      ],
    );
  }
}
