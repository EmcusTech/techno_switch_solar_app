import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:Technoswitch/ble/ble_process.dart';
import 'package:Technoswitch/features/peripherals/diagnostics/controllers/diagnostic_info_controller.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:Technoswitch/widgets/common/peripheral_sheet_chrome.dart';

/// One displayed diagnostic row. [index] is the payload slot in [AdcValues.labels].
class _DiagnosticRow {
  const _DiagnosticRow(this.label, this.index);

  final String label;
  final int index;
}

class _DiagnosticGroup {
  const _DiagnosticGroup(
    this.title,
    this.countLabel,
    this.iconAsset,
    this.rows,
  );

  final String title;
  final String countLabel;
  final String iconAsset;
  final List<_DiagnosticRow> rows;
}

/// Sense channels shown in the diagnostics table, in display order.
/// `WD_RESET`, `INP1_SENSE`, and `INP2_SENSE` are omitted.
const List<_DiagnosticGroup> _diagnosticGroups = [
  _DiagnosticGroup(
    StringConstants.zones,
    StringConstants.threeReadings,
    AssetConstants.diagnosticZonesIcon,
    [
      _DiagnosticRow(StringConstants.diagnosticZone1, 5),
      _DiagnosticRow(StringConstants.diagnosticZone2, 6),
      _DiagnosticRow(StringConstants.diagnosticZone3, 7),
    ],
  ),
  _DiagnosticGroup(
    StringConstants.sounders,
    StringConstants.threeReadings,
    AssetConstants.diagnosticSoundersIcon,
    [
      _DiagnosticRow(StringConstants.sounders1, 2),
      _DiagnosticRow(StringConstants.sounders2, 3),
      _DiagnosticRow(StringConstants.sounders3, 4),
    ],
  ),
  _DiagnosticGroup(
    StringConstants.extinguishOut,
    StringConstants.oneReadings,
    AssetConstants.diagnosticExtOutIcon,
    [_DiagnosticRow(StringConstants.diagnosticExtOut, 8)],
  ),
  _DiagnosticGroup(
    StringConstants.power,
    StringConstants.fourReadings,
    AssetConstants.diagnosticPowerIcon,
    [
      _DiagnosticRow(StringConstants.diagnosticVaux, 1),
      _DiagnosticRow(StringConstants.diagnosticVin, 0),
      _DiagnosticRow(StringConstants.batteryVoltage, 11),
      _DiagnosticRow(StringConstants.mainsVoltage, 12),
    ],
  ),
  _DiagnosticGroup(
    StringConstants.others,
    StringConstants.oneReadings,
    AssetConstants.diagnosticOthersIcon,
    [_DiagnosticRow(StringConstants.earthDetection, 9)],
  ),
];

class DiagnosticInfoBottomSheet extends StatefulWidget {
  final String deviceId;
  final VoidCallback onDownload;
  final VoidCallback onStop;

  const DiagnosticInfoBottomSheet({
    super.key,
    required this.deviceId,
    required this.onDownload,
    required this.onStop,
  });

  @override
  State<DiagnosticInfoBottomSheet> createState() =>
      _DiagnosticInfoBottomSheetState();
}

class _DiagnosticInfoBottomSheetState extends State<DiagnosticInfoBottomSheet> {
  static const Color _headerRed = ColorConstants.primary;
  final ScrollController scrollController = ScrollController();
  late final DiagnosticInfoController controller;

  /// Diagnostic has no external refresh trigger; the base controller still
  /// expects one, so the View owns a throwaway notifier.
  final ValueNotifier<int> _refreshTrigger = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    controller = Get.put(
      DiagnosticInfoController(
        deviceId: widget.deviceId,
        refreshTrigger: _refreshTrigger,
      ),
    );
  }

  @override
  void dispose() {
    scrollController.dispose();
    Get.delete<DiagnosticInfoController>();
    _refreshTrigger.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final manager = controller.manager;
    if (manager == null) {
      return const SizedBox.shrink();
    }

    final BleProcess process = manager.bleProcess;
    final List<ValueNotifier<double>> readings = process.adcSenseValues;

    return SafeArea(
      child: ConstrainedBox(
        constraints: peripheralSheetConstraints(context),
        child: Container(
          decoration: BoxDecoration(
            color: PeripheralSheetChrome.lipColor,
            borderRadius: PeripheralSheetChrome.topRadius(),
          ),
          child: Padding(
            padding: EdgeInsets.only(top: PeripheralSheetChrome.lipPadding),
            child: Container(
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: ColorConstants.white,
                borderRadius: PeripheralSheetChrome.topRadius(),
              ),
              child: Stack(
                children: [
                  const PeripheralSheetHeaderRow(),
                  Padding(
                    padding: EdgeInsets.only(
                      left: 24,
                      right: 24,
                      top: 16,
                      bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const PeripheralSheetDragHandle(),
                        Text(
                          StringConstants.diagnostics,
                          style: StyleConstants.textDark14w700Style,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          StringConstants.diagnosticsSubtitle,
                          style: StyleConstants.textGray14w400Style,
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: Padding(
                            padding: peripheralSheetScrollPadding(),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: const Color(0xFF696969),
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  children: [
                                    const _TableHeader(),
                                    Expanded(
                                      child: AnimatedBuilder(
                                        animation: Listenable.merge(readings),
                                        builder: (context, _) {
                                          return ListView(
                                            controller: scrollController,
                                            physics: const BouncingScrollPhysics(
                                              parent:
                                                  AlwaysScrollableScrollPhysics(),
                                            ),
                                            children: [
                                              for (final group
                                                  in _diagnosticGroups) ...[
                                                _GroupHeader(group: group),
                                                for (
                                                  var i = 0;
                                                  i < group.rows.length;
                                                  i++
                                                )
                                                  _ReadingRow(
                                                    label: group.rows[i].label,
                                                    value: _reading(
                                                      readings,
                                                      group.rows[i].index,
                                                    ),
                                                    showDivider:
                                                        i <
                                                        group.rows.length - 1,
                                                  ),
                                              ],
                                            ],
                                          );
                                        },
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.fromLTRB(4, 12, 4, 4),
                                      child: Text(
                                        StringConstants
                                            .diagnosticsReadingsShown,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF8A8A8E),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ValueListenableBuilder<bool>(
                          valueListenable: process.isAdcSetupFetchCommandActive,
                          builder: (context, isFetchActive, _) {
                            return SizedBox(
                              height: 44,
                              width: double.infinity,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: ColorConstants.white,
                                  backgroundColor: _headerRed,
                                  side: const BorderSide(color: _headerRed),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                ),
                                onPressed:
                                    isFetchActive
                                        ? widget.onStop
                                        : widget.onDownload,
                                child: Text(
                                  isFetchActive
                                      ? StringConstants.stop
                                      : StringConstants.start,
                                  style: StyleConstants.white16w600Style,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _reading(List<ValueNotifier<double>> readings, int index) {
    return '${readings[index].value.toStringAsFixed(2)}V';
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: ColorConstants.primary,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(8),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              StringConstants.diagnosticsChannel,
              style: StyleConstants.white14w600Style,
            ),
          ),
          Text(
            StringConstants.diagnosticsReading,
            style: StyleConstants.white14w600Style,
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.group});

  final _DiagnosticGroup group;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF3F4F6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SvgPicture.asset(group.iconAsset, width: 18, height: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(group.title, style: StyleConstants.black16w600Style),
          ),
          Text(group.countLabel, style: StyleConstants.textGray14w400Style),
        ],
      ),
    );
  }
}

class _ReadingRow extends StatelessWidget {
  const _ReadingRow({
    required this.label,
    required this.value,
    required this.showDivider,
  });

  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: showDivider ? const Color(0xFFE6E6E8) : Colors.transparent,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(child: Text(label, style: StyleConstants.black14w500Style)),
          Text(value, style: StyleConstants.black14w500Style),
        ],
      ),
    );
  }
}
