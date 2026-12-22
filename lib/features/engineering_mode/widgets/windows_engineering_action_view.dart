import 'package:flutter/material.dart';
import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:flutter_svg/svg.dart';

/// Shared Engineering Mode action screen for Default All, Clear Events,
/// and Restart Panel. Start sends [major]. A waiting command shows the
/// reply result. A command that does not wait shows [sentTitle] instead.
class WindowsEngineeringActionView extends StatefulWidget {
  const WindowsEngineeringActionView({
    super.key,
    required this.controller,
    required this.major,
    required this.headerIcon,
    required this.title,
    required this.subtitle,
    required this.baseIcon,
    this.successIcon = '',
    this.failedIcon = '',
    required this.warningIcon,
    required this.confirmTitle,
    required this.confirmHint,
    required this.confirmNote,
    required this.startLabel,
    this.successTitle = '',
    this.successMessage = '',
    this.failedTitle = '',
    this.failedMessage = '',
    this.waitForReply = true,
    this.sentTitle,
    this.sentMessage,
  });

  final ProjectDashboardController controller;
  final int major;
  final String headerIcon;
  final String title;
  final String subtitle;
  final String baseIcon;
  final String successIcon;
  final String failedIcon;
  final String warningIcon;
  final String confirmTitle;
  final String confirmHint;
  final String confirmNote;
  final String startLabel;
  final String successTitle;
  final String successMessage;
  final String failedTitle;
  final String failedMessage;
  final bool waitForReply;
  final String? sentTitle;
  final String? sentMessage;

  @override
  State<WindowsEngineeringActionView> createState() =>
      _WindowsEngineeringActionViewState();
}

class _WindowsEngineeringActionViewState
    extends State<WindowsEngineeringActionView> {
  bool _sending = false;
  bool? _succeeded;
  bool _sent = false;
  int _run = 0;

  @override
  void dispose() {
    widget.controller.bleController.bleProcess.cancelEngineeringMajorWait();
    super.dispose();
  }

  Future<void> _start() async {
    if (_sending) return;
    final int run = ++_run;
    setState(() {
      _sending = true;
      _succeeded = null;
      _sent = false;
    });
    if (!widget.waitForReply) {
      try {
        if (!DemoBle.enabled) {
          await widget.controller.bleController.bleProcess.sendEngineeringMajor(
            widget.major,
          );
        }
      } catch (_) {}
      if (!mounted || run != _run) return;
      setState(() {
        _sending = false;
        _sent = true;
      });
      return;
    }
    try {
      if (DemoBle.enabled) {
        await Future<void>.delayed(const Duration(seconds: 5));
      } else {
        await widget.controller.bleController.bleProcess
            .sendEngineeringMajorAndWait(widget.major);
      }
      if (!mounted || run != _run) return;
      setState(() {
        _sending = false;
        _succeeded = true;
      });
    } catch (_) {
      if (!mounted || run != _run) return;
      setState(() {
        _sending = false;
        _succeeded = false;
      });
    }
  }

  void _retest() {
    setState(() {
      _succeeded = null;
      _sent = false;
      _sending = false;
    });
  }

  String get _graphicPath {
    if (!widget.waitForReply) return widget.baseIcon;
    if (_succeeded == true) return widget.successIcon;
    if (_succeeded == false) return widget.failedIcon;
    return widget.baseIcon;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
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
                  widget.headerIcon,
                  color: ColorConstants.primary,
                ),
              ),
              const SizedBox(width: 18),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title, style: StyleConstants.black18w700Style),
                  const SizedBox(height: 4),
                  Text(
                    widget.subtitle,
                    style: StyleConstants.textGray14w400Style,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 28),
          Divider(color: ColorConstants.borderMedium, height: 1),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: SvgPicture.asset(
                      _graphicPath,
                      width: 380,
                      height: 380,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(width: 80),
                Expanded(
                  flex: 4,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child:
                          _sent
                              ? _SentCard(
                                warningIcon: widget.warningIcon,
                                title: widget.sentTitle ?? '',
                                message: widget.sentMessage ?? '',
                              )
                              : _succeeded == null
                              ? _ConfirmCard(
                                warningIcon: widget.warningIcon,
                                title: widget.confirmTitle,
                                hint: widget.confirmHint,
                                note: widget.confirmNote,
                                startLabel: widget.startLabel,
                                onStart: _sending ? null : _start,
                              )
                              : _ResultCard(
                                succeeded: _succeeded!,
                                successTitle: widget.successTitle,
                                successMessage: widget.successMessage,
                                failedTitle: widget.failedTitle,
                                failedMessage: widget.failedMessage,
                                onRetest: _retest,
                              ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmCard extends StatelessWidget {
  const _ConfirmCard({
    required this.warningIcon,
    required this.title,
    required this.hint,
    required this.note,
    required this.startLabel,
    required this.onStart,
  });

  final String warningIcon;
  final String title;
  final String hint;
  final String note;
  final String startLabel;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorConstants.borderMedium),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(warningIcon, height: 22),
              const SizedBox(width: 8),
              Text(
                title,
                style: StyleConstants.black16w600Style.copyWith(fontSize: 22),
              ),
            ],
          ),
          Text(hint, style: StyleConstants.textGray14w400Style),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SvgPicture.asset(
                AssetConstants.engModeCheckIcon,
                width: 20,
                height: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  note,
                  style: StyleConstants.black16w500Style.copyWith(
                    color: const Color(0xFF343943),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 120),
          Divider(color: ColorConstants.borderMedium, height: 1),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onStart,
              style: FilledButton.styleFrom(
                backgroundColor: ColorConstants.primary,
                disabledBackgroundColor: ColorConstants.primary.withValues(
                  alpha: 0.5,
                ),
                padding: const EdgeInsets.symmetric(vertical: 24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(
                Icons.play_arrow,
                color: ColorConstants.white,
                size: 32,
              ),
              label: Text(
                startLabel,
                style: StyleConstants.white14w600Style.copyWith(fontSize: 24),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SentCard extends StatelessWidget {
  const _SentCard({
    required this.warningIcon,
    required this.title,
    required this.message,
  });

  final String warningIcon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorConstants.borderMedium),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(warningIcon, height: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: StyleConstants.black16w600Style.copyWith(fontSize: 22),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(message, style: StyleConstants.textGray14w400Style),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.succeeded,
    required this.successTitle,
    required this.successMessage,
    required this.failedTitle,
    required this.failedMessage,
    required this.onRetest,
  });

  final bool succeeded;
  final String successTitle;
  final String successMessage;
  final String failedTitle;
  final String failedMessage;
  final VoidCallback onRetest;

  @override
  Widget build(BuildContext context) {
    final Color accent =
        succeeded ? ColorConstants.success : ColorConstants.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: succeeded ? const Color(0xFFEFFFEF) : const Color(0xFFFDE9EA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
                    succeeded ? Icons.check : Icons.close,
                    color: ColorConstants.white,
                    size: 36,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              succeeded ? successTitle : failedTitle,
              textAlign: TextAlign.center,
              style: StyleConstants.black16w700Style.copyWith(
                color: accent,
                fontSize: 24,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              succeeded ? successMessage : failedMessage,
              textAlign: TextAlign.center,
              style: StyleConstants.textGray16w400Style.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 28),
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
