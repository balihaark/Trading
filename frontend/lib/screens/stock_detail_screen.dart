import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:candlesticks/candlesticks.dart' as chart;
import '../config/app_theme.dart';
import '../providers/candle_provider.dart';
import '../providers/market_hours_provider.dart';
import '../data/models/hive/watchlist_item.dart';
import '../providers/portfolio_provider.dart';
import 'widgets/gemini_insights_card.dart';

class StockDetailScreen extends ConsumerStatefulWidget {
  final String symbol;
  final double initialPrice;

  const StockDetailScreen({super.key, required this.symbol, required this.initialPrice});

  @override
  ConsumerState<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends ConsumerState<StockDetailScreen> {
  String _selectedRange = '1D';
  DateTime? _customFrom;
  DateTime? _customTo;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final isMarketOpen = ref.watch(isMarketOpenProvider);
    final watchlist = ref.watch(watchlistProvider);
    final isWatched = watchlist.contains(widget.symbol);

    final bool isCustom = _selectedRange == 'CUSTOM' && _customFrom != null && _customTo != null;
    final candlesAsync = isCustom
        ? ref.watch(candleCustomRangeProvider((symbol: widget.symbol, from: _customFrom!, to: _customTo!)))
        : ref.watch(candleProvider((symbol: widget.symbol, range: _selectedRange)));

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.symbol, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1.5, color: cs.onSurface)),
            Text('NSE INDIA', style: TextStyle(fontSize: 10, color: cs.onSurface.withOpacity(0.35), fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 4, top: 12, bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isMarketOpen ? appColors.profit.withOpacity(0.15) : Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              isMarketOpen ? '● LIVE' : '● CLOSED',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: isMarketOpen ? appColors.profit : Colors.orange,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: appColors.accent),
            tooltip: 'Sync from Zerodha',
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: const Text('Syncing latest market data...'), backgroundColor: appColors.cardBg),
              );
              try {
                await ref.read(backendServiceProvider).syncCandles(widget.symbol);
                ref.invalidate(candleProvider((symbol: widget.symbol, range: _selectedRange)));
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: const Text('Market data synchronized!'), backgroundColor: appColors.profit),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Sync failed: $e'), backgroundColor: appColors.loss),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: Icon(isWatched ? Icons.auto_awesome_motion : Icons.auto_awesome_motion_outlined,
                color: isWatched ? appColors.accent : cs.onSurface.withOpacity(0.3)),
            onPressed: () async {
              final repo = ref.read(portfolioRepositoryProvider);
              if (isWatched) {
                await repo.removeFromWatchlist(widget.symbol);
              } else {
                await repo.addToWatchlist(WatchlistItem(symbol: widget.symbol, exchange: 'NSE', addedDate: DateTime.now()));
              }
              ref.read(portfolioNotifierProvider.notifier).refresh();
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildPriceHeader(isMarketOpen, appColors),
            _buildRangeSelector(cs, appColors),
            if (isCustom && _customFrom != null && _customTo != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${_formatDate(_customFrom!)}  →  ${_formatDate(_customTo!)}',
                  style: TextStyle(color: appColors.textMuted, fontSize: 11),
                ),
              ),
            SizedBox(
              height: 400,
              child: candlesAsync.when(
                data: (candles) {
                  if (candles.length < 20) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(candles.isEmpty ? Icons.cloud_download_outlined : Icons.auto_graph,
                              color: appColors.textMuted.withOpacity(0.5), size: 48),
                          const SizedBox(height: 12),
                          Text(
                            candles.isEmpty
                                ? 'No chart data for this stock.'
                                : 'Not enough data points to plot the chart.',
                            style: TextStyle(color: appColors.textMuted),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            candles.isEmpty
                                ? 'Pulls history from Zerodha (~30s)'
                                : 'Collected ${candles.length}/20 points. Fetching more history...',
                            style: TextStyle(color: appColors.textMuted.withOpacity(0.6), fontSize: 11),
                          ),
                          const SizedBox(height: 16),
                          _SyncButton(
                            symbol: widget.symbol,
                            onSyncComplete: () {
                              ref.invalidate(candleProvider((symbol: widget.symbol, range: _selectedRange)));
                              if (_customFrom != null && _customTo != null) {
                                ref.invalidate(candleCustomRangeProvider((symbol: widget.symbol, from: _customFrom!, to: _customTo!)));
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  }
                  final chartCandles = candles.map((c) => chart.Candle(
                    date: c.time, high: c.high, low: c.low, open: c.open, close: c.close, volume: c.volume.toDouble(),
                  )).toList();
                  return chart.Candlesticks(candles: chartCandles);
                },
                loading: () => Center(child: CircularProgressIndicator(color: appColors.accent)),
                error: (e, _) => Center(child: Text('History fetch deferred: $e',
                    style: TextStyle(color: appColors.textMuted, fontSize: 12))),
              ),
            ),
            const SizedBox(height: 10),
            GeminiInsightsCard(symbol: widget.symbol, currentPrice: widget.initialPrice),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

  Widget _buildPriceHeader(bool isMarketOpen, AppColors appColors) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.initialPrice > 0 ? '₹${widget.initialPrice.toStringAsFixed(2)}' : '---',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.onSurface, letterSpacing: -1),
              ),
              Text('LAST TRADED PRICE',
                  style: TextStyle(fontSize: 10, color: appColors.textMuted, fontWeight: FontWeight.bold, letterSpacing: 1)),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isMarketOpen ? appColors.profit.withOpacity(0.1) : Colors.orange.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isMarketOpen ? appColors.profit.withOpacity(0.2) : Colors.orange.withOpacity(0.15)),
            ),
            child: Text(
              isMarketOpen ? 'REAL-TIME' : 'HISTORICAL',
              style: TextStyle(
                color: isMarketOpen ? appColors.profit : Colors.orange,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRangeSelector(ColorScheme cs, AppColors appColors) {
    final ranges = ['1D', '5D', '1M', '6M', 'YTD', 'CUSTOM'];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: ranges.map((range) {
            final isSelected = _selectedRange == range;
            return GestureDetector(
              onTap: () async {
                if (range == 'CUSTOM') {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                    initialDateRange: _customFrom != null && _customTo != null
                        ? DateTimeRange(start: _customFrom!, end: _customTo!)
                        : DateTimeRange(start: DateTime.now().subtract(const Duration(days: 30)), end: DateTime.now()),
                  );
                  if (picked != null) {
                    setState(() {
                      _selectedRange = 'CUSTOM';
                      _customFrom = picked.start;
                      _customTo = picked.end;
                    });
                  }
                } else {
                  setState(() => _selectedRange = range);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? appColors.accent.withOpacity(0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? appColors.accent : (range == 'CUSTOM' ? appColors.border : Colors.transparent),
                  ),
                ),
                child: Row(
                  children: [
                    if (range == 'CUSTOM') Icon(Icons.calendar_month, size: 12, color: appColors.textMuted),
                    if (range == 'CUSTOM') const SizedBox(width: 4),
                    Text(
                      range,
                      style: TextStyle(
                        color: isSelected ? appColors.accent : appColors.textMuted,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _SyncButton extends StatefulWidget {
  final String symbol;
  final VoidCallback onSyncComplete;
  const _SyncButton({required this.symbol, required this.onSyncComplete});
  @override
  State<_SyncButton> createState() => _SyncButtonState();
}

class _SyncButtonState extends State<_SyncButton> {
  bool _loading = false;
  String _status = '';

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    if (_loading) {
      return Column(children: [
        CircularProgressIndicator(color: appColors.accent, strokeWidth: 2),
        const SizedBox(height: 12),
        Text(_status.isEmpty ? 'Connecting to Zerodha...' : _status,
            style: TextStyle(color: appColors.textMuted, fontSize: 11)),
      ]);
    }
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: appColors.accent.withOpacity(0.1),
        foregroundColor: appColors.accent,
        side: BorderSide(color: appColors.accent, width: 0.5),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
      onPressed: () async {
        setState(() { _loading = true; _status = 'Fetching from Zerodha...'; });
        try {
          final service = ProviderScope.containerOf(context).read(backendServiceProvider);
          await service.syncCandles(widget.symbol);
          if (mounted) setState(() { _status = 'Done! Reloading chart...'; });
          await Future.delayed(const Duration(milliseconds: 800));
          if (mounted) setState(() { _loading = false; _status = ''; });
          widget.onSyncComplete();
        } catch (e) {
          if (mounted) {
            setState(() { _loading = false; _status = ''; });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Sync failed. Zerodha token may be expired.\n$e'),
                backgroundColor: appColors.loss,
                duration: const Duration(seconds: 6),
              ),
            );
          }
        }
      },
      icon: const Icon(Icons.download, size: 16),
      label: const Text('Fetch from Zerodha', style: TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}
