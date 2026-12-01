import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:Technoswitch/ble/ble_process.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/features/dashboard/widgets/windows/windows_dashboard_side_bar.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';

class WindowsDashboardTileConfig {
  const WindowsDashboardTileConfig({
    required this.label,
    required this.iconPath,
    required this.onTap,
    this.isDisabled = false,
    this.iconHeight,
    this.iconWidth,
  });

  final String label;
  final String iconPath;
  final VoidCallback onTap;
  final bool isDisabled;
  final double? iconHeight;
  final double? iconWidth;
}

class PeripheralTile extends StatelessWidget {
  const PeripheralTile({
    super.key,
    required this.controller,
    required this.config,
  });

  final ProjectDashboardController controller;
  final WindowsDashboardTileConfig config;

  @override
  Widget build(BuildContext context) {
    final process = controller.bleController.bleProcess;
    return ListenableBuilder(
      listenable: Listenable.merge([
        process.sessionAccessCodeReady,
        process.newEventLogProgress,
        controller.selectedWindowsTile,
      ]),
      builder: (context, _) {
        final locked = !process.sessionAccessCodeReady.value;
        final downloading = process.newEventLogPhase != NewEventLogPhase.idle;
        final inactive =
            config.isDisabled ||
            locked ||
            (downloading && config.label != StringConstants.eventLog);
        final isSelected =
            controller.selectedWindowsTile.value == config.label && !locked;
        return MouseRegion(
          cursor:
              inactive ? SystemMouseCursors.basic : SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () async {
              if (inactive) return;
              controller.pendingWindowsTileLabel = config.label;
              await controller.onPeripheralTileTap(config.onTap);
            },
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color:
                          isSelected
                              ? ColorConstants.primary.withValues(alpha: 0.1)
                              : ColorConstants.backgroundSubtle,
                      border: Border.all(
                        color:
                            isSelected
                                ? ColorConstants.primary
                                : ColorConstants.borderMedium,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: SvgPicture.asset(
                        config.iconPath,
                        colorFilter: ColorFilter.mode(
                          inactive
                              ? ColorConstants.textGray.withValues(alpha: 0.2)
                              : ColorConstants.primary,
                          BlendMode.srcIn,
                        ),
                        height: config.iconHeight ?? 24.r,
                        width: config.iconWidth ?? 24.r,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  config.label,
                  style:
                      inactive
                          ? StyleConstants.textSecondary10w500Style.copyWith(
                            fontSize: 12.r,
                            color: ColorConstants.textGray.withValues(
                              alpha: 0.2,
                            ),
                          )
                          : StyleConstants.textSecondary10w500Style.copyWith(
                            fontSize: 12.r,
                          ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class WindowsDashboardTileGrid extends StatelessWidget {
  /// Width of one overview tile cell, matching the 4-column square grid.
  static double overviewCellSize(double screenWidth) {
    const double pagePadding = 36;
    const double dividers = 2;
    const double gridPadding = 40;
    const double gridGaps = 12 * 3;
    final double contentWidth = screenWidth - pagePadding;
    final double columnWidth =
        (contentWidth - WindowsDashboardSideBar.collapsedWidth - dividers) / 3;
    final double gridWidth = columnWidth - gridPadding;
    return (gridWidth - gridGaps) / 4;
  }

  const WindowsDashboardTileGrid({
    super.key,
    required this.controller,
    required this.tiles,
    this.crossAxisCount = 5,
    this.heightFactor,
  });

  final ProjectDashboardController controller;
  final List<WindowsDashboardTileConfig> tiles;
  final int crossAxisCount;
  final double? heightFactor;

  @override
  Widget build(BuildContext context) {
    final grid = GridView.count(
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: [
        for (final tile in tiles)
          PeripheralTile(controller: controller, config: tile),
      ],
    );
    final double? factor = heightFactor;
    if (factor == null) return grid;
    final size = MediaQuery.sizeOf(context);
    return SizedBox(
      height: (size.height + size.width) * factor,
      width: double.infinity,
      child: grid,
    );
  }
}
