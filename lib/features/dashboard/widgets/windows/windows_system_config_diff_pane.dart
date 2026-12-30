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
            Text(
              'Configuration differences',
              style: StyleConstants.black16w700Style,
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
                          SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: ColorConstants.primary,
                                side: const BorderSide(
                                  color: ColorConstants.primary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed:
                                  widget.controller.onSystemConfigMismatchTap,
                              child: Text(
                                'Retry',
                                style: StyleConstants.primary16w600Style,
                              ),
                            ),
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
            _actionButtons(),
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

  Widget _actionButtons() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final uploadButton = _filledActionButton(
          label: 'Upload to panel',
          onPressed: widget.controller.uploadLocalConfigFromDiff,
        );
        final downloadButton = _outlinedActionButton(
          label: 'Download from panel',
          onPressed: widget.controller.downloadPanelConfigFromDiff,
        );

        if (constraints.maxWidth < 700) {
          return Column(
            children: [
              SizedBox(width: double.infinity, child: downloadButton),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: uploadButton),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: downloadButton),
            const SizedBox(width: 12),
            Expanded(child: uploadButton),
          ],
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
        child: CustomScrollView(
          controller: _verticalTableScrollController,
          slivers: [
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _tableRow(rows[index], rowIndex: index),
                childCount: rows.length,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableRow(SystemConfigDiffRow row, {required int rowIndex}) {
    final values = <String>[
      _emptyToDash(row.section),
      _emptyToDash(row.option),
      _emptyToDash(row.localValue),
      _emptyToDash(row.panelValue),
    ];
    return Table(
      columnWidths: _tableColumnWidths,
      children: [
        TableRow(
          decoration: BoxDecoration(
            color:
                rowIndex.isEven
                    ? ColorConstants.backgroundSubtle
                    : ColorConstants.white,
          ),
          children: [
            for (
              var columnIndex = 0;
              columnIndex < values.length;
              columnIndex++
            )
              _tableCell(
                index: columnIndex,
                height: 32,
                child: Text(
                  values[columnIndex],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: StyleConstants.textDark14w500Style,
                ),
              ),
          ],
        ),
      ],
    );
  }

  static String _emptyToDash(String value) =>
      value.trim().isEmpty ? '-' : value;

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

  Widget _outlinedActionButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: ColorConstants.primary,
          side: const BorderSide(color: ColorConstants.primary),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: onPressed,
        child: Text(label, style: StyleConstants.primary16w600Style),
      ),
    );
  }

  Widget _filledActionButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: ColorConstants.primary,
          disabledBackgroundColor: Colors.grey.shade400,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: onPressed,
        child: Text(label, style: StyleConstants.white16w600Style),
      ),
    );
  }
}
