import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:Technoswitch/ble/demo/demo_ble.dart';
import 'package:Technoswitch/features/dashboard/widgets/windows/windows_peripheral_tile.dart';
import 'package:Technoswitch/utils/constants/asset_constants.dart';
import 'package:Technoswitch/models/log_model.dart';
import 'package:Technoswitch/models/new_event_log_progress.dart';
import 'package:Technoswitch/utils/constants/color_constants.dart';
import 'package:Technoswitch/utils/constants/string_constants.dart';
import 'package:Technoswitch/utils/constants/style_constants.dart';
import 'package:Technoswitch/utils/timestamp_converter.dart';
import 'package:Technoswitch/widgets/common/app_notice.dart';

class NewEventLogValuesScreen extends StatefulWidget {
  const NewEventLogValuesScreen({
    super.key,
    required this.progress,
    this.embedded = false,
    this.showTitle = true,
    this.title,
  });

  final ValueNotifier<NewEventLogProgress> progress;
  final bool embedded;
  final bool showTitle;
  final String? title;

  @override
  State<NewEventLogValuesScreen> createState() =>
      _NewEventLogValuesScreenState();
}

class _NewEventLogValuesScreenState extends State<NewEventLogValuesScreen> {
  int _shownNoticeId = 0;

  void _showNotice(NewEventLogProgress value) {
    final String? message = value.notice;
    if (message == null || value.noticeId == _shownNoticeId) return;
    final int noticeId = value.noticeId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _shownNoticeId == noticeId) return;
      _shownNoticeId = noticeId;
      showAppNotice(context, message: message);
    });
  }

  Widget _progressBody() {
    return ValueListenableBuilder<NewEventLogProgress>(
      valueListenable: widget.progress,
      builder: (context, value, _) {
        if (!value.failed) _showNotice(value);
        if (value.failed) {
          return _RetrievalFailure(message: value.notice);
        }
        if (value.parsing) {
          return Stack(
            fit: StackFit.expand,
            children: [
              _RetrievalProgress(percent: value.percent),
              const _EventLogParsingPop(),
            ],
          );
        }
        if (!value.done) return _RetrievalProgress(percent: value.percent);
        return _EventLogGrid(logs: value.logs);
      },
    );
  }

  String get _title => widget.title ?? StringConstants.eventLog;

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      return ColoredBox(
        color: ColorConstants.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.showTitle)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                child: Text(
                  _title,
                  style: StyleConstants.textDark14w700Style,
                ),
              ),
            Expanded(child: _progressBody()),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: ColorConstants.backgroundGray,
      appBar: AppBar(
        title: Text(_title, style: StyleConstants.textDark14w700Style),
        backgroundColor: ColorConstants.surfaceOffWhite,
        foregroundColor: ColorConstants.black,
        elevation: 0,
      ),
      body: _progressBody(),
    );
  }
}

class _RetrievalFailure extends StatelessWidget {
  const _RetrievalFailure({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final String text =
        message != null && message!.trim().isNotEmpty
            ? message!.trim()
            : StringConstants.somethingWentWrong;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: StyleConstants.textDark16w700Style,
        ),
      ),
    );
  }
}

class _EventLogParsingPop extends StatelessWidget {
  const _EventLogParsingPop();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ColorConstants.black.withAlpha(90),
      child: Center(
        child: Material(
          color: ColorConstants.white,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 28),
            child: Text(
              StringConstants.parsing,
              style: StyleConstants.textDark16w700Style,
            ),
          ),
        ),
      ),
    );
  }
}

class _RetrievalProgress extends StatelessWidget {
  const _RetrievalProgress({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$percent%', style: StyleConstants.textDark16w700Style),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: percent / 100,
              minHeight: 8,
              backgroundColor: ColorConstants.surfaceBorder,
              color: ColorConstants.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _EventIdFilter {
  const _EventIdFilter(this.label, [this.start]);

  final String label;
  final int? start;

  bool matches(LogModel log) {
    final int? block = start;
    if (block == null) return true;
    final int? eventId = int.tryParse(log.eventId ?? '');
    if (eventId == null) return false;
    return eventId >= block && eventId < block + 0x1000;
  }
}

const List<_EventIdFilter> _eventIdFilters = <_EventIdFilter>[
  _EventIdFilter('All'),
  _EventIdFilter('General', 0x1000),
  _EventIdFilter('Disablement', 0x2000),
  _EventIdFilter('Fire', 0x3000),
  _EventIdFilter('Fault', 0x4000),
  _EventIdFilter('Gas/EXT OUT', 0x5000),
];

class _EventLogGrid extends StatefulWidget {
  const _EventLogGrid({
    required this.logs,
    this.showClassFilters = true,
    this.eventFilterIndex = 0,
    this.componentEventIds,
  });

  final List<LogModel> logs;
  final bool showClassFilters;
  final int eventFilterIndex;
  final Set<int>? componentEventIds;

  @override
  State<_EventLogGrid> createState() => _EventLogGridState();
}

enum _LogSortColumn { eventNo, timestamp, eventType, configText, eventText }

class _EventLogGridState extends State<_EventLogGrid> {
  final TextEditingController _search = TextEditingController();
  final ScrollController _filterScroll = ScrollController();
  final ScrollController _tableScroll = ScrollController();
  _LogSortColumn? _sortColumn;
  bool _sortAscending = true;
  int _selectedFilter = 0;

  int get _activeFilter {
    if (!widget.showClassFilters) return widget.eventFilterIndex;
    return _selectedFilter;
  }

  @override
  void dispose() {
    _search.dispose();
    _filterScroll.dispose();
    _tableScroll.dispose();
    super.dispose();
  }

  List<({LogModel log, int eventNo})> get _visibleLogs {
    final List<({LogModel log, int eventNo})> entries = [
      for (var index = 0; index < widget.logs.length; index++)
        (log: widget.logs[index], eventNo: index + 1),
    ];
    final _EventIdFilter eventFilter = _eventIdFilters[_activeFilter];
    final Set<int>? componentEventIds = widget.componentEventIds;
    final List<({LogModel log, int eventNo})> byClass =
        entries.where((({LogModel log, int eventNo}) entry) {
          if (!eventFilter.matches(entry.log)) return false;
          if (componentEventIds == null) return true;
          final int? eventId = int.tryParse(entry.log.eventId ?? '');
          if (eventId == null) return false;
          return componentEventIds.contains(eventId);
        }).toList();
    final String query = _search.text.trim().toLowerCase();
    final List<({LogModel log, int eventNo})> filtered =
        query.isEmpty
            ? byClass
            : byClass.where((({LogModel log, int eventNo}) entry) {
              return _cells(
                entry.log,
                entry.eventNo,
              ).any((String cell) => cell.toLowerCase().contains(query));
            }).toList();
    final _LogSortColumn? column = _sortColumn;
    if (column == null) return filtered;
    final List<({LogModel log, int eventNo})> sorted = List.of(filtered);
    sorted.sort((
      ({LogModel log, int eventNo}) a,
      ({LogModel log, int eventNo}) b,
    ) {
      final int compared = _compare(a, b, column);
      return _sortAscending ? compared : -compared;
    });
    return sorted;
  }

  void _toggleSort(_LogSortColumn column) {
    setState(() {
      if (_sortColumn != column) {
        _sortColumn = column;
        _sortAscending = true;
        return;
      }
      if (_sortAscending) {
        _sortAscending = false;
        return;
      }
      _sortColumn = null;
      _sortAscending = true;
    });
  }

  int _compare(
    ({LogModel log, int eventNo}) a,
    ({LogModel log, int eventNo}) b,
    _LogSortColumn column,
  ) {
    switch (column) {
      case _LogSortColumn.eventNo:
        if (DemoBle.devMode) {
          final int aId = int.tryParse(a.log.eventId ?? '') ?? 0;
          final int bId = int.tryParse(b.log.eventId ?? '') ?? 0;
          return aId.compareTo(bId);
        }
        return a.eventNo.compareTo(b.eventNo);
      case _LogSortColumn.timestamp:
        final DateTime? aTime = a.log.eventDateTime;
        final DateTime? bTime = b.log.eventDateTime;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return -1;
        if (bTime == null) return 1;
        return aTime.compareTo(bTime);
      case _LogSortColumn.eventType:
        return _source(
          a.log,
        ).toLowerCase().compareTo(_source(b.log).toLowerCase());
      case _LogSortColumn.eventText:
        return _naturalCompare(_orDash(a.log.text), _orDash(b.log.text));
      case _LogSortColumn.configText:
        return _naturalCompare(
          _orDash(a.log.configText),
          _orDash(b.log.configText),
        );
    }
  }

  void _scrollFilters(double delta) {
    if (!_filterScroll.hasClients) return;
    final double target = (_filterScroll.offset + delta).clamp(
      0,
      _filterScroll.position.maxScrollExtent,
    );
    _filterScroll.animateTo(
      target,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  Widget _classFilterRow() {
    return SizedBox(
      height: 34,
      child: Row(
        children: [
          SvgPicture.asset(AssetConstants.tsFilterIcon, width: 16, height: 16),
          const SizedBox(width: 6),
          Text('Filter :', style: StyleConstants.textDark14w500Style),
          SizedBox(width: 12),
          // IconButton(
          //   onPressed: () => _scrollFilters(-140),
          //   icon: const Icon(Icons.chevron_left, size: 18),
          //   visualDensity: VisualDensity.compact,
          //   color: ColorConstants.black,
          // ),
          Expanded(
            child: ListView.separated(
              controller: _filterScroll,
              scrollDirection: Axis.horizontal,
              itemCount: _eventIdFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final bool selected = index == _selectedFilter;
                return InkWell(
                  onTap: () => setState(() => _selectedFilter = index),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color:
                          selected
                              ? ColorConstants.primary
                              : ColorConstants.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color:
                            selected
                                ? ColorConstants.primary
                                : const Color(0xFF3D3D3D),
                      ),
                    ),
                    child: Text(
                      _eventIdFilters[index].label,
                      style:
                          selected
                              ? StyleConstants.white14w500Style
                              : StyleConstants.textDark14w500Style,
                    ),
                  ),
                );
              },
            ),
          ),
          // IconButton(
          //   onPressed: () => _scrollFilters(140),
          //   icon: const Icon(Icons.chevron_right, size: 18),
          //   visualDensity: VisualDensity.compact,
          //   color: ColorConstants.black,
          // ),
        ],
      ),
    );
  }

  Widget _sortHeader(String title, _LogSortColumn column) {
    final bool active = _sortColumn == column;
    return InkWell(
      onTap: () => _toggleSort(column),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title),
          const SizedBox(width: 6),
          SizedBox(
            width: 16,
            height: 16,
            child: Center(
              child: SvgPicture.asset(
                !active
                    ? AssetConstants.tsSortIcon
                    : _sortAscending
                    ? AssetConstants.tsSortUpArrow
                    : AssetConstants.tsSortUpDown,
                width: active ? 8 : 16,
                height: active ? 6 : 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const Map<int, String> _sourceNames = <int, String>{
    0: 'Zone',
    1: 'Input',
    2: 'Hold',
    3: 'Relay',
    4: 'Sounder',
    5: 'Panel',
  };

  static const Color _oddRowColor = Color(0xFFF4F4F4);

  static const List<String> _columns = <String>[
    DemoBle.devMode ? 'Event id' : 'Event no',
    'Timestamp',
    'Event type',
    'Configuration text',
    'Event text',
  ];

  @override
  Widget build(BuildContext context) {
    final List<({LogModel log, int eventNo})> logs = _visibleLogs;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 40,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    style: StyleConstants.textDark14w500Style,
                    decoration: InputDecoration(
                      hintText:
                          'Search for Event Text, Configuration text, Time stamp, Event Type or Event No',
                      hintStyle: StyleConstants.textDisabled14w500Style,
                      isDense: true,
                      contentPadding: const EdgeInsets.fromLTRB(12, 10, 0, 10),
                      filled: true,
                      fillColor: ColorConstants.white,
                      suffixIcon: IconButton(
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                        },
                        icon: const Icon(
                          Icons.close,
                          color: ColorConstants.primary,
                          size: 18,
                        ),
                      ),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.horizontal(
                          left: Radius.circular(4),
                        ),
                        borderSide: BorderSide(
                          color: ColorConstants.surfaceBorder,
                        ),
                      ),
                      enabledBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.horizontal(
                          left: Radius.circular(4),
                        ),
                        borderSide: BorderSide(
                          color: ColorConstants.surfaceBorder,
                        ),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.horizontal(
                          left: Radius.circular(4),
                        ),
                        borderSide: BorderSide(color: ColorConstants.primary),
                      ),
                    ),
                  ),
                ),
                Material(
                  color: ColorConstants.primary,
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(4),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => setState(() {}),
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.search,
                        color: ColorConstants.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (widget.showClassFilters) ...[
            const SizedBox(height: 12),
            _classFilterRow(),
            const SizedBox(height: 12),
          ] else
            const SizedBox(height: 12),
          Expanded(child: _table(logs)),
        ],
      ),
    );
  }

  Widget _table(List<({LogModel log, int eventNo})> logs) {
    final String emptyMessage =
        widget.logs.isEmpty ? 'No event logs' : 'No matching logs';
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: ColorConstants.surfaceBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _headerTable(),
          Expanded(
            child:
                logs.isEmpty
                    ? Center(
                      child: Text(
                        emptyMessage,
                        style: StyleConstants.textDark14w500Style,
                      ),
                    )
                    : _bodyTable(logs),
          ),
        ],
      ),
    );
  }

  static const Map<int, TableColumnWidth> _tableColumnWidths =
      <int, TableColumnWidth>{
        0: FixedColumnWidth(128),
        1: FlexColumnWidth(2),
        2: FlexColumnWidth(1),
        3: FlexColumnWidth(2),
        4: FlexColumnWidth(2),
      };

  Widget _headerTable() {
    return ColoredBox(
      color: ColorConstants.primary,
      child: DefaultTextStyle(
        style: StyleConstants.white14w500Style,
        child: Table(
          columnWidths: _tableColumnWidths,
          children: [
            TableRow(
              children: [
                for (var index = 0; index < _columns.length; index++)
                  _tableCell(
                    index: index,
                    height: 36,
                    child: _sortHeader(
                      _columns[index],
                      _LogSortColumn.values[index],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _bodyTable(List<({LogModel log, int eventNo})> logs) {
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
        controller: _tableScroll,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _tableScroll,
          child: Table(
            columnWidths: _tableColumnWidths,
            children: [
              for (var row = 0; row < logs.length; row++)
                TableRow(
                  decoration: BoxDecoration(
                    color: row.isEven ? _oddRowColor : ColorConstants.white,
                  ),
                  children: [
                    for (var index = 0; index < _columns.length; index++)
                      _tableCell(
                        index: index,
                        height: 32,
                        child: Text(
                          _cells(logs[row].log, logs[row].eventNo)[index],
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
          right: index == _columns.length - 1 ? 8 : 0,
        ),
        child: Align(alignment: Alignment.centerLeft, child: child),
      ),
    );
  }

  static List<String> _cells(LogModel log, int eventNo) {
    return <String>[
      DemoBle.devMode ? _eventId(log) : '$eventNo',
      log.eventDateTime == null
          ? '0'
          : TimestampConverter.formatTimestamp(log.eventDateTime!),
      _source(log),
      _orDash(log.configText),
      _orDash(log.text),
    ];
  }

  static String _eventId(LogModel log) {
    final int? eventNo = int.tryParse(log.eventId ?? '');
    if (eventNo == null) return log.eventId ?? '—';
    return '0x${eventNo.toRadixString(16).toUpperCase()}';
  }

  static String _orDash(String? value) {
    if (value == null || value.isEmpty) return '—';
    return value;
  }

  static final RegExp _naturalChunks = RegExp(r'(\d+|\D+)');

  static int _naturalCompare(String a, String b) {
    final List<String> aParts =
        _naturalChunks
            .allMatches(a.toLowerCase())
            .map((Match m) => m.group(0)!)
            .toList();
    final List<String> bParts =
        _naturalChunks
            .allMatches(b.toLowerCase())
            .map((Match m) => m.group(0)!)
            .toList();
    final int n = aParts.length < bParts.length ? aParts.length : bParts.length;
    for (int i = 0; i < n; i++) {
      final String ap = aParts[i];
      final String bp = bParts[i];
      final int? an = int.tryParse(ap);
      final int? bn = int.tryParse(bp);
      final int compared =
          (an != null && bn != null) ? an.compareTo(bn) : ap.compareTo(bp);
      if (compared != 0) return compared;
    }
    return aParts.length.compareTo(bParts.length);
  }

  static String _source(LogModel log) {
    final int? type = log.par0;
    final int? number = log.par1;
    if (type == null || number == null) return '—';
    final String name = _sourceNames[type] ?? type.toString();
    if (type == 5) return name;
    return '$name ${number + 1}';
  }
}

/// Right-hand pane for a live session. The table is the event-log grid;
/// rows appear as the panel pushes them, newest first.
class LiveEventValuesScreen extends StatefulWidget {
  const LiveEventValuesScreen({
    super.key,
    required this.logs,
    required this.sessionOpen,
    required this.paneToken,
    required this.onStart,
    required this.onEnd,
    required this.onPaneClosed,
  });

  final ValueNotifier<List<LogModel>> logs;
  final ValueNotifier<bool> sessionOpen;
  final int paneToken;
  final VoidCallback onStart;
  final VoidCallback onEnd;
  final void Function(int token) onPaneClosed;

  @override
  State<LiveEventValuesScreen> createState() => _LiveEventValuesScreenState();
}

class _LiveEventValuesScreenState extends State<LiveEventValuesScreen> {
  @override
  void dispose() {
    widget.onPaneClosed(widget.paneToken);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ColorConstants.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
            child: Row(
              children: [
                Text(
                  StringConstants.liveEvents,
                  style: StyleConstants.textDark14w700Style,
                ),
                const Spacer(),
                ValueListenableBuilder<bool>(
                  valueListenable: widget.sessionOpen,
                  builder: (context, open, _) {
                    return Row(
                      children: [
                        _LiveEventActionButton(
                          label: StringConstants.start,
                          enabled: !open,
                          filled: true,
                          onPressed: widget.onStart,
                        ),
                        const SizedBox(width: 8),
                        _LiveEventActionButton(
                          label: 'End',
                          enabled: open,
                          filled: false,
                          onPressed: widget.onEnd,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: ValueListenableBuilder<List<LogModel>>(
              valueListenable: widget.logs,
              builder: (context, logs, _) {
                return _EventLogGrid(logs: logs.reversed.toList());
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveEventActionButton extends StatelessWidget {
  const _LiveEventActionButton({
    required this.label,
    required this.enabled,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ButtonStyle style = ElevatedButton.styleFrom(
      backgroundColor: filled ? ColorConstants.primary : ColorConstants.white,
      foregroundColor: filled ? ColorConstants.white : ColorConstants.primary,
      disabledBackgroundColor: ColorConstants.surfaceBorder,
      disabledForegroundColor: ColorConstants.textGray,
      elevation: 0,
      minimumSize: const Size(88, 36),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: filled ? ColorConstants.primary : ColorConstants.primary,
        ),
      ),
    );
    return ElevatedButton(
      style: style,
      onPressed: enabled ? onPressed : null,
      child: Text(
        label,
        style: StyleConstants.white14w600Style.copyWith(
          color:
              enabled
                  ? (filled ? ColorConstants.white : ColorConstants.primary)
                  : ColorConstants.textGray,
        ),
      ),
    );
  }
}

/// Large live-log window. Listening starts when the window opens.
/// Closing it sends the end command.
class LiveEventLogsDialog extends StatefulWidget {
  const LiveEventLogsDialog({
    super.key,
    required this.logs,
    required this.sessionOpen,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onRefresh,
    required this.onClosed,
  });

  final ValueNotifier<List<LogModel>> logs;
  final ValueNotifier<bool> sessionOpen;
  final VoidCallback onStart;
  final Future<void> Function() onPause;
  final Future<bool> Function() onResume;
  final VoidCallback onRefresh;
  final VoidCallback onClosed;

  @override
  State<LiveEventLogsDialog> createState() => _LiveEventLogsDialogState();
}

class _LiveEventLogsDialogState extends State<LiveEventLogsDialog> {
  bool _started = false;
  bool _busy = false;
  bool _closed = false;
  int _classFilter = 0;
  final Set<int> _componentFilters = <int>{};

  static const List<({String label, String icon, double iconSize})>
  _components = <({String label, String icon, double iconSize})>[
    (label: 'Relay', icon: AssetConstants.peripheralRelayIcon, iconSize: 34),
    (label: 'Input', icon: AssetConstants.peripheralInputIcon, iconSize: 28),
    (label: 'Zones', icon: AssetConstants.peripheralZonesIcon, iconSize: 22),
    (
      label: 'Sounder',
      icon: AssetConstants.peripheralSounderIcon,
      iconSize: 22,
    ),
    (
      label: 'Prog/Hold',
      icon: AssetConstants.peripheralProgHoldIcon,
      iconSize: 24,
    ),
    (label: 'Aux', icon: AssetConstants.peripheralAuxIcon, iconSize: 32),
    (label: 'L-Bus', icon: AssetConstants.peripheralLBusIcon, iconSize: 22),
    (label: 'Ext Out', icon: AssetConstants.peripheralExtOutIcon, iconSize: 32),
  ];

  static const List<Set<int>> _componentEventIds = <Set<int>>[
    <int>{0x2010, 0x2011},
    <int>{
      0x101D,
      0x101E,
      0x2003,
      0x2004,
      0x4003,
      0x4024,
      0x4025,
      0x4026,
      0x4027,
    },
    <int>{
      0x101B,
      0x101C,
      0x1021,
      0x1022,
      0x1023,
      0x1024,
      0x1028,
      0x2005,
      0x2006,
      0x200A,
      0x200B,
      0x3002,
      0x3003,
      0x4009,
      0x401C,
      0x401D,
      0x401E,
      0x401F,
    },
    <int>{
      0x101F,
      0x1020,
      0x2002,
      0x2007,
      0x2008,
      0x2009,
      0x2012,
      0x400A,
      0x4020,
      0x4021,
      0x4022,
      0x4023,
    },
    <int>{0x200C, 0x200D, 0x4002, 0x4028, 0x4029, 0x402A, 0x402B},
    <int>{0x4005},
    <int>{},
    <int>{
      0x200E,
      0x200F,
      0x5000,
      0x5001,
      0x5002,
      0x5003,
      0x5004,
      0x5005,
      0x5006,
      0x5007,
      0x5008,
      0x5009,
      0x500A,
      0x500B,
      0x500C,
      0x500D,
      0x500E,
      0x500F,
      0x5010,
      0x5011,
      0x5012,
      0x5013,
      0x5014,
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _closed) return;
      setState(() => _started = true);
      widget.onStart();
    });
  }

  Future<void> _togglePause() async {
    if (_busy || _closed || !_started) return;
    setState(() => _busy = true);
    if (widget.sessionOpen.value) {
      await widget.onPause();
    } else {
      await widget.onResume();
    }
    if (!mounted) return;
    setState(() => _busy = false);
  }

  void _close() {
    if (_closed) return;
    _closed = true;
    widget.onClosed();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final double cell = WindowsDashboardTileGrid.overviewCellSize(size.width);
    const double tileGap = 12;
    const double panePadding = 16;
    final double leftWidth = cell * 4 + tileGap * 3 + panePadding * 2;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 36, vertical: 28),
      backgroundColor: ColorConstants.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: SizedBox(
        width: size.width * 0.86,
        height: size.height * 0.82,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(),
            const Divider(height: 1, color: ColorConstants.surfaceBorder),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: leftWidth, child: _leftPane()),
                  const VerticalDivider(
                    width: 1,
                    color: ColorConstants.surfaceBorder,
                  ),
                  Expanded(child: _rightPane()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: ColorConstants.primary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
      ),
      child: Row(
        children: [
          Text('Live Logs', style: StyleConstants.white16w600Style),
          const Spacer(),
          IconButton(
            onPressed: _close,
            icon: const Icon(Icons.close, color: ColorConstants.white),
          ),
        ],
      ),
    );
  }

  Widget _leftPane() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Action Buttons', style: StyleConstants.black16w500Style),
              const SizedBox(height: 12),
              ValueListenableBuilder<bool>(
                valueListenable: widget.sessionOpen,
                builder: (context, running, _) {
                  final bool showResume = _started && !running;
                  return Row(
                    children: [
                      _actionButton(
                        label: showResume ? 'Resume' : 'Pause',
                        color:
                            showResume
                                ? ColorConstants.success
                                : ColorConstants.highAmber,
                        icon: showResume ? Icons.play_arrow : Icons.pause,
                        onPressed: _busy || !_started ? null : _togglePause,
                      ),
                      const SizedBox(width: 12),
                      _actionButton(
                        label: 'Refresh',
                        color: ColorConstants.accentBlue,
                        icon: Icons.refresh,
                        onPressed: widget.onRefresh,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          SizedBox(height: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Filter by', style: StyleConstants.black16w500Style),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var index = 0; index < _eventIdFilters.length; index++)
                    _chip(
                      label: _eventIdFilters[index].label,
                      selected: index == _classFilter,
                      onTap: () => setState(() => _classFilter = index),
                    ),
                ],
              ),
            ],
          ),
          SizedBox(height: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Component Filter', style: StyleConstants.black16w500Style),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1,
                children: [
                  for (var index = 0; index < _components.length; index++)
                    _componentTile(index),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rightPane() {
    return ValueListenableBuilder<List<LogModel>>(
      valueListenable: widget.logs,
      builder: (context, logs, _) {
        return _EventLogGrid(
          logs: logs.reversed.toList(),
          showClassFilters: false,
          eventFilterIndex: _classFilter,
          componentEventIds:
              _componentFilters.isEmpty
                  ? null
                  : <int>{
                    for (final int index in _componentFilters)
                      ..._componentEventIds[index],
                  },
        );
      },
    );
  }

  Widget _actionButton({
    required String label,
    required Color color,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        width: 40.w,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 24.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: ColorConstants.white, size: 22),
              SizedBox(width: 8),
              Text(label, style: StyleConstants.white18w400Style),
            ],
          ),
        ),
      ),
    );
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: ColorConstants.white,
        elevation: 0,
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label, style: StyleConstants.white14w600Style),
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? ColorConstants.primary : ColorConstants.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? ColorConstants.primary : const Color(0xFF3D3D3D),
          ),
        ),
        child: Text(
          label,
          style:
              selected
                  ? StyleConstants.white14w500Style
                  : StyleConstants.textDark14w500Style,
        ),
      ),
    );
  }

  Widget _componentTile(int index) {
    final bool selected = _componentFilters.contains(index);
    final ({String label, String icon, double iconSize}) item =
        _components[index];
    return Column(
      children: [
        Expanded(
          child: InkWell(
            onTap:
                () => setState(() {
                  if (!_componentFilters.add(index)) {
                    _componentFilters.remove(index);
                  }
                }),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              decoration: BoxDecoration(
                color:
                    selected
                        ? ColorConstants.primary.withValues(alpha: 0.1)
                        : ColorConstants.backgroundSubtle,
                border: Border.all(
                  color:
                      selected
                          ? ColorConstants.primary
                          : ColorConstants.borderMedium,
                  width: selected ? 2 : 1,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: SvgPicture.asset(
                  item.icon,
                  colorFilter: const ColorFilter.mode(
                    ColorConstants.primary,
                    BlendMode.srcIn,
                  ),
                  height: item.iconSize.r,
                  width: item.iconSize.r,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          item.label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: StyleConstants.textSecondary10w500Style.copyWith(
            fontSize: 12.r,
          ),
        ),
      ],
    );
  }
}
