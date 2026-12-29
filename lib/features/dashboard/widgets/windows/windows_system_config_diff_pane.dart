import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:Technoswitch/features/dashboard/controllers/project_dashboard_controller.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:Technoswitch/utils/panel_config/system_config_diff.dart';

class WindowsSystemConfigDiffPane extends StatefulWidget {
  const WindowsSystemConfigDiffPane({super.key, required this.controller});

  final ProjectDashboardController controller;

  @override
  State<WindowsSystemConfigDiffPane> createState() =>
      _WindowsSystemConfigDiffPaneState();
}

class _WindowsSystemConfigDiffPaneState
    extends State<WindowsSystemConfigDiffPane> {
  static const double _minimumTableWidth = 720;
  static const Map<int, TableColumnWidth> _tableColumnWidths =
      <int, TableColumnWidth>{
        0: FlexColumnWidth(1.2),
        1: FlexColumnWidth(1.5),
        2: FlexColumnWidth(1.6),
        3: FlexColumnWidth(1.6),
      };

  final ScrollController _horizontalTableScrollController = ScrollController();
  final ScrollController _verticalTableScrollController = ScrollController();

  @override
  void dispose() {
    _horizontalTableScrollController.dispose();
    _verticalTableScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ColorConstants.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Configuration differences',
                    style: StyleConstants.black16w700Style,
                  ),
                ),
                IconButton(
                  tooltip: 'Cancel',
                  onPressed: widget.controller.closeSystemConfigDiff,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ValueListenableBuilder<SystemConfigDiffResult?>(
                valueListenable: widget.controller.systemConfigDiff,
                builder: (context, result, _) {
                  if (result == null || result.isLoading) {
                    return const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text(
                            'Downloading panel configuration for comparison...',
                          ),
                        ],
                      ),
                    );
                  }
                  if (result.errorMessage != null) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            result.errorMessage!,
                            textAlign: TextAlign.center,
                            style: StyleConstants.textSecondary14w400Style,
                          ),
                          const SizedBox(height: 12),
                          _actionButton(
                            label: 'Retry',
                            filled: false,
                            onPressed:
                                widget.controller.onSystemConfigMismatchTap,
                          ),
                        ],
                      ),
                    );
                  }
                  if (result.rows.isEmpty) {
                    return const Center(
                      child: Text(
                        'No option differences were found in the configuration.',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return _buildTable(result.rows);
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _actionButton(
                  label: 'Cancel',
                  filled: false,
                  onPressed: widget.controller.closeSystemConfigDiff,
                ),
                const SizedBox(width: 8),
                _actionButton(
                  label: 'Upload to panel',
                  filled: false,
                  onPressed: widget.controller.uploadLocalConfigFromDiff,
                ),
                const SizedBox(width: 8),
                _actionButton(
                  label: 'Download from panel',
                  filled: true,
                  onPressed: widget.controller.downloadPanelConfigFromDiff,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTable(List<SystemConfigDiffRow> rows) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double tableWidth =
            constraints.maxWidth < _minimumTableWidth
                ? _minimumTableWidth
                : constraints.maxWidth;
        return Scrollbar(
          controller: _horizontalTableScrollController,
          thumbVisibility: tableWidth > constraints.maxWidth,
          child: SingleChildScrollView(
            controller: _horizontalTableScrollController,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: ColorConstants.surfaceBorder),
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [_tableHeader(), Expanded(child: _tableBody(rows))],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _tableHeader() {
    const List<String> headings = <String>[
      'Section',
      'Option',
      'Local config',
      'Panel config',
    ];
    return ColoredBox(
      color: ColorConstants.primary,
      child: DefaultTextStyle(
        style: StyleConstants.white14w500Style,
        child: Table(
          columnWidths: _tableColumnWidths,
          children: <TableRow>[
            TableRow(
              children: <Widget>[
                for (var index = 0; index < headings.length; index++)
                  _tableCell(
                    index: index,
                    height: 36,
                    child: Text(headings[index]),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableBody(List<SystemConfigDiffRow> rows) {
    final List<List<String>> values = <List<String>>[
      for (final row in rows)
        <String>[row.section, row.option, row.localValue, row.panelValue],
    ];
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: const <PointerDeviceKind>{
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
          PointerDeviceKind.stylus,
        },
      ),
      child: Scrollbar(
        controller: _verticalTableScrollController,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _verticalTableScrollController,
          child: Table(
            columnWidths: _tableColumnWidths,
            children: <TableRow>[
              for (var rowIndex = 0; rowIndex < values.length; rowIndex++)
                TableRow(
                  decoration: BoxDecoration(
                    color:
                        rowIndex.isEven
                            ? ColorConstants.backgroundSubtle
                            : ColorConstants.white,
                  ),
                  children: <Widget>[
                    for (
                      var columnIndex = 0;
                      columnIndex < values[rowIndex].length;
                      columnIndex++
                    )
                      _tableCell(
                        index: columnIndex,
                        height: 32,
                        child: Text(
                          values[rowIndex][columnIndex],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: StyleConstants.textDark14w500Style,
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

  Widget _tableCell({
    required int index,
    required double height,
    required Widget child,
  }) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.only(
          left: index == 0 ? 8 : 0,
          right: index == _tableColumnWidths.length - 1 ? 8 : 0,
        ),
        child: Align(alignment: Alignment.centerLeft, child: child),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required bool filled,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: filled ? ColorConstants.primary : ColorConstants.white,
        foregroundColor: filled ? ColorConstants.white : ColorConstants.primary,
        elevation: 0,
        minimumSize: const Size(88, 36),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: ColorConstants.primary),
        ),
      ),
      onPressed: onPressed,
      child: Text(
        label,
        style:
            filled
                ? StyleConstants.white14w600Style
                : StyleConstants.primary14w600Style,
      ),
    );
  }
}
