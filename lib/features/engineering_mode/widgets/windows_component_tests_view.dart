import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/ble_process.dart';
import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';

enum _LedStep { ready, running, observation, recorded }

/// Component tests opened from Engineering Mode. Only LED Test sends a command.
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
  _LedStep _step = _LedStep.ready;
  String? _error;
  int _run = 0;

  BleProcess get _process => widget.controller.bleController.bleProcess;

  @override
  void dispose() {
    _run++;
    if (!DemoBle.enabled) {
      _process.cancelLedTest();
    }
    super.dispose();
  }

  Future<void> _start() async {
    final int run = ++_run;
    setState(() {
      _step = _LedStep.running;
      _error = null;
    });
    try {
      if (DemoBle.enabled) {
        await Future<void>.delayed(const Duration(milliseconds: 800));
      } else {
        await _process.startLedTest();
      }
      if (!mounted || run != _run) return;
      setState(() => _step = _LedStep.observation);
    } catch (error) {
      if (!mounted || run != _run) return;
      setState(() {
        _step = _LedStep.ready;
        _error = _errorText(error);
      });
    }
  }

  void _record() {
    setState(() => _step = _LedStep.recorded);
  }

  void _retest() {
    setState(() {
      _step = _LedStep.ready;
      _error = null;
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
          child: _TestList(onBack: widget.onBack),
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
                    const Icon(
                      Icons.lightbulb_outline,
                      color: ColorConstants.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      StringConstants.ledTest,
                      style: StyleConstants.black18w700Style,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  StringConstants.ledTestSubtitle,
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
                          child: Image.asset(
                            AssetConstants.panelIconImage,
                            height: 220,
                            fit: BoxFit.contain,
                          ),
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

  Widget _statusCard() {
    return switch (_step) {
      _LedStep.ready => _ReadyCard(error: _error, onStart: _start),
      _LedStep.running => const _RunningCard(),
      _LedStep.observation => _ObservationCard(onAnswer: _record),
      _LedStep.recorded => _RecordedCard(onRetest: _retest),
    };
  }
}

class _TestList extends StatelessWidget {
  const _TestList({required this.onBack});

  final VoidCallback onBack;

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
          const _TestTile(
            icon: Icons.lightbulb_outline,
            label: StringConstants.ledTest,
            selected: true,
          ),
          const _TestTile(icon: Icons.dialpad, label: StringConstants.keypadTest),
          const _TestTile(
            icon: Icons.volume_up_outlined,
            label: StringConstants.buzzerTest,
          ),
          const _TestTile(
            icon: Icons.show_chart,
            label: StringConstants.relayTest,
          ),
          const _TestTile(
            icon: Icons.campaign_outlined,
            label: StringConstants.sounderTest,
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
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? ColorConstants.primary : ColorConstants.textDark;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFDE8EA) : const Color(0xFFF4F4F5),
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
    );
  }
}

class _ReadyCard extends StatelessWidget {
  const _ReadyCard({required this.error, required this.onStart});

  final String? error;
  final VoidCallback onStart;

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
          Text(
            StringConstants.startLedTestHint,
            style: StyleConstants.textGray14w400Style,
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(error!, style: StyleConstants.primary14w500Style),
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
            label: Text(
              StringConstants.startLedTest,
              style: StyleConstants.white14w600Style,
            ),
          ),
        ],
      ),
    );
  }
}

class _RunningCard extends StatelessWidget {
  const _RunningCard();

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
            StringConstants.runningLedSequence,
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
  const _ObservationCard({required this.onAnswer});

  final VoidCallback onAnswer;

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
                StringConstants.ledTestObservation,
                style: StyleConstants.black16w700Style,
              ),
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
  const _RecordedCard({required this.onRetest});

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
            StringConstants.ledObservationRecorded,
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
