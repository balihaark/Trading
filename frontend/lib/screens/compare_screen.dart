import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../config/app_theme.dart';
import '../providers/analytics_provider.dart';
import 'widgets/theme_toggle.dart';


class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key});

  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> with SingleTickerProviderStateMixin {
  final Set<String> _selected = {};
  late TabController _tabController;

  static const _accentColors = [
    Color(0xFF00D1FF), Color(0xFF00FFA3), Color(0xFFFFD700), Color(0xFFFF6B6B),
    Color(0xFFDA70D6), Color(0xFFFF8C42), Color(0xFF7DF9FF), Color(0xFFB5EAD7),
    Color(0xFFFFDFBA), Color(0xFFC9B6E4),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final symbolsAsync = ref.watch(activeSymbolsProvider);
    final appColors = context.appColors;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('BLAUPLUG', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 14)),
            const Spacer(),
            Text('COMPARE',
                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1, fontSize: 12, color: appColors.accent)),
          ],
        ),
        actions: const [
          ThemeToggle(),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: appColors.accent,
          labelColor: appColors.accent,
          unselectedLabelColor: cs.onSurface.withOpacity(0.4),
          tabs: const [Tab(text: 'Daily P&L'), Tab(text: 'Volume'), Tab(text: 'Detailed Metrics')],
        ),
      ),
      body: Column(
        children: [
          // ── Symbol Selector ────────────────────────────────────
          Container(
            color: cs.surface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.tune, color: appColors.accent, size: 16),
                  const SizedBox(width: 6),
                  Text('Select symbols (max 10)', style: TextStyle(color: cs.onSurface.withOpacity(0.6), fontSize: 12)),
                  const Spacer(),
                  if (_selected.isNotEmpty)
                    GestureDetector(
                      onTap: () => setState(() => _selected.clear()),
                      child: Text('Clear', style: TextStyle(color: appColors.loss, fontSize: 12)),
                    ),
                ]),
                const SizedBox(height: 8),
                symbolsAsync.when(
                  loading: () => SizedBox(
                    height: 36,
                    child: Center(child: CircularProgressIndicator(color: appColors.accent, strokeWidth: 2)),
                  ),
                  error: (e, _) => Text('Error: $e', style: TextStyle(color: appColors.loss, fontSize: 12)),
                  data: (symbols) {
                    if (symbols.isEmpty) {
                      return Text('No symbols available.',
                          style: TextStyle(color: appColors.textMuted, fontSize: 12));
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Autocomplete<String>(
                          optionsBuilder: (TextEditingValue textEditingValue) {
                            final query = textEditingValue.text.toLowerCase();
                            if (query.isEmpty) {
                              return symbols.where((s) => !_selected.contains(s)).take(15);
                            }
                            return symbols.where((String option) {
                              return option.toLowerCase().contains(query) && !_selected.contains(option);
                            });
                          },
                          displayStringForOption: (option) => '', // Clears the field automatically upon selection
                          onSelected: (String selection) {
                            setState(() {
                              if (_selected.length < 10) _selected.add(selection);
                            });
                          },
                          fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                            return TextField(
                              controller: controller,
                              focusNode: focusNode,
                              style: TextStyle(color: cs.onSurface, fontSize: 13),
                              decoration: InputDecoration(
                                hintText: 'Search or add symbols to compare...',
                                hintStyle: TextStyle(color: appColors.textMuted, fontSize: 13),
                                prefixIcon: Icon(Icons.search, color: appColors.accent, size: 18),
                                filled: true,
                                fillColor: appColors.surfaceHigh,
                                isDense: true,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                              ),
                              onSubmitted: (val) {
                                // Add exact match if user presses enter directly
                                final exactList = symbols.where((s) => s.toLowerCase() == val.toLowerCase() && !_selected.contains(s)).toList();
                                if (exactList.isNotEmpty && _selected.length < 10) {
                                  setState(() => _selected.add(exactList.first));
                                  controller.clear();
                                }
                              },
                            );
                          },
                          optionsViewBuilder: (context, onSelected, options) {
                            return Align(
                              alignment: Alignment.topLeft,
                              child: Material(
                                elevation: 8,
                                borderRadius: BorderRadius.circular(8),
                                color: appColors.surfaceHigh,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(maxHeight: 200, maxWidth: MediaQuery.of(context).size.width - 32),
                                  child: ListView.builder(
                                    padding: EdgeInsets.zero,
                                    shrinkWrap: true,
                                    itemCount: options.length,
                                    itemBuilder: (context, index) {
                                      final option = options.elementAt(index);
                                      return InkWell(
                                        onTap: () => onSelected(option),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                          child: Text(option, style: TextStyle(color: cs.onSurface, fontSize: 13, fontWeight: FontWeight.bold)),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        if (_selected.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8, runSpacing: 8,
                            children: _selected.map((sym) => Chip(
                              label: Text(sym, style: TextStyle(color: appColors.accent, fontSize: 11, fontWeight: FontWeight.bold)),
                              backgroundColor: appColors.accent.withOpacity(0.1),
                              deleteIcon: Icon(Icons.close, size: 14, color: appColors.accent),
                              onDeleted: () => setState(() => _selected.remove(sym)),
                              side: BorderSide.none,
                              padding: EdgeInsets.zero,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            )).toList(),
                          )
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          // ── Charts ─────────────────────────────────────────────
          Expanded(
            child: _selected.isEmpty
                ? _emptyState(appColors)
                : _CompareCharts(
                    key: ValueKey(_selected.join(',')),
                    symbols: _selected.toList(),
                    tabController: _tabController,
                    colors: _accentColors,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(AppColors appColors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.compare_arrows, size: 64, color: appColors.textMuted.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('Select symbols above to compare',
              style: TextStyle(color: appColors.textMuted, fontSize: 14)),
        ],
      ),
    );
  }
}

class _CompareCharts extends ConsumerWidget {
  final List<String> symbols;
  final TabController tabController;
  final List<Color> colors;

  const _CompareCharts({super.key, required this.symbols, required this.tabController, required this.colors});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = context.appColors;
    final compareAsync = ref.watch(compareProvider(symbols));
    final metricsAsync = ref.watch(compareMetricsProvider(symbols));

    return compareAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: appColors.accent)),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Could not load comparison data:\n$e',
              style: TextStyle(color: appColors.textMuted, fontSize: 12), textAlign: TextAlign.center),
        ),
      ),
      data: (data) {
        return TabBarView(
          controller: tabController,
          children: [
            _buildBarChart(context, data, 'pnl', '₹', 'Daily P&L', appColors),
            _buildBarChart(context, data, 'volume', '', 'Volume', appColors),
            metricsAsync.when(
              loading: () => Center(child: CircularProgressIndicator(color: appColors.accent)),
              error: (e, _) => Center(child: Text('Metrics sync deferred: $e',
                  style: TextStyle(color: appColors.textMuted))),
              data: (metrics) => _buildMetricsTable(context, metrics, appColors),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMetricsTable(BuildContext context, Map<String, Map<String, dynamic>> metrics, AppColors appColors) {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 24,
            headingTextStyle: TextStyle(color: appColors.accent, fontWeight: FontWeight.bold, fontSize: 12),
            dataTextStyle: TextStyle(color: cs.onSurface.withOpacity(0.7), fontSize: 13),
            columns: const [
              DataColumn(label: Text('SYMBOL')),
              DataColumn(label: Text('LTP'), numeric: true),
              DataColumn(label: Text('24H HIGH'), numeric: true),
              DataColumn(label: Text('24H LOW'), numeric: true),
              DataColumn(label: Text('24H VOL')),
            ],
            rows: symbols.map((sym) {
              final m = metrics[sym] ?? {};
              final ltp = double.tryParse(m['ltp']?.toString() ?? '0') ?? 0.0;
              final high = double.tryParse(m['high_24h']?.toString() ?? '0') ?? 0.0;
              final low = double.tryParse(m['low_24h']?.toString() ?? '0') ?? 0.0;
              final vol = double.tryParse(m['volume_24h']?.toString() ?? '0') ?? 0.0;
              return DataRow(cells: [
                DataCell(Text(sym, style: TextStyle(fontWeight: FontWeight.bold, color: cs.onSurface))),
                DataCell(Text('₹${ltp.toStringAsFixed(2)}')),
                DataCell(Text('₹${high.toStringAsFixed(2)}')),
                DataCell(Text('₹${low.toStringAsFixed(2)}')),
                DataCell(Text(vol > 1000000 ? '${(vol / 1000000).toStringAsFixed(1)}M' : vol.toInt().toString())),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildBarChart(BuildContext context, List<Map<String, dynamic>> data, String field,
      String prefix, String label, AppColors appColors) {
    final cs = Theme.of(context).colorScheme;
    final values = data.map((d) => (d[field] as num).toDouble()).toList();
    final maxVal = values.fold(0.0, (m, v) => v.abs() > m ? v.abs() : m);
    // Guard maxY to prevent flat charts and handle tiny values
    final chartMax = maxVal < 0.1 ? 1.0 : maxVal;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Wrap(
            spacing: 16, runSpacing: 8,
            children: List.generate(data.length, (i) {
              final val = values[i];
              final legendColor = field == 'pnl' 
                  ? (val >= 0 ? appColors.profit : appColors.loss) 
                  : colors[i % colors.length];
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 10, height: 10,
                      decoration: BoxDecoration(color: legendColor, borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 6),
                  Text(data[i]['symbol'].toString(), style: TextStyle(color: cs.onSurface.withOpacity(0.7), fontSize: 11)),
                ],
              );
            }),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 320,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
                child: BarChart(BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: chartMax * 1.5,
                  minY: field == 'pnl' ? -chartMax * 1.5 : 0,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      tooltipBgColor: appColors.surfaceHigh,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final item = data[group.x.toInt()];
                        return BarTooltipItem(
                          '${item['symbol']}\n$prefix${rod.toY.toStringAsFixed(2)}',
                          TextStyle(color: cs.onSurface, fontSize: 12),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 45,
                      getTitlesWidget: (v, m) {
                        String text = '';
                        if (v >= 1000000) text = '${(v / 1000000).toStringAsFixed(1)}M';
                        else if (v >= 1000) text = '${(v / 1000).toStringAsFixed(1)}K';
                        else text = v.toInt().toString();
                        return Text(text, style: TextStyle(fontSize: 8, color: cs.onSurface.withOpacity(0.4)));
                      },
                    )),
                    bottomTitles: AxisTitles(sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, m) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= data.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(data[idx]['symbol'].toString(),
                              style: TextStyle(fontSize: 9, color: cs.onSurface.withOpacity(0.6))),
                        );
                      },
                    )),
                  ),
                  gridData: FlGridData(
                    show: true, drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(color: appColors.border, strokeWidth: 1),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(data.length, (i) {
                    final val = values[i];
                    final color = field == 'pnl'
                        ? (val >= 0 ? appColors.profit : appColors.loss)
                        : colors[i % colors.length];
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: val,
                          fromY: 0,
                          color: color,
                          width: data.length > 5 ? 18 : 24,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4), bottom: Radius.circular(4)),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: chartMax * 1.5,
                            color: cs.onSurface.withOpacity(0.03),
                          ),
                        )
                      ],
                    );
                  }),
                )),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(children: [
                    Expanded(child: Text('Symbol', style: TextStyle(color: appColors.accent, fontSize: 11, fontWeight: FontWeight.bold))),
                    Expanded(child: Text(label, textAlign: TextAlign.right, style: TextStyle(color: appColors.accent, fontSize: 11, fontWeight: FontWeight.bold))),
                  ]),
                  Divider(color: appColors.border, height: 16),
                  ...List.generate(data.length, (i) {
                    final val = values[i];
                    final color = field == 'pnl'
                        ? (val >= 0 ? appColors.profit : appColors.loss)
                        : colors[i % colors.length];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Expanded(child: Text(data[i]['symbol'].toString(),
                            style: TextStyle(color: cs.onSurface, fontSize: 12, fontWeight: FontWeight.w500))),
                        Expanded(child: Text('$prefix${val.toStringAsFixed(2)}',
                            textAlign: TextAlign.right,
                            style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w900))),
                      ]),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );

  }
}
