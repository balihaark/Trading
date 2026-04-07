import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_theme.dart';

import 'main_screen.dart';
import 'stock_detail_screen.dart';
import '../providers/candle_provider.dart';
import '../providers/market_hours_provider.dart';
import 'widgets/theme_toggle.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ws = ref.watch(websocketProvider);
    final marketData = ws.ticks;
    final wsMarketStatus = ws.marketStatus;
    final isLive = wsMarketStatus.isOpen && marketData.isNotEmpty;
    final appColors = context.appColors;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('BLAUPLUG', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16)),
            const Spacer(),
            Text('ANALYTICS',
                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 11, color: appColors.accent)),
          ],
        ),
        actions: [
          const ThemeToggle(),
          IconButton(
            icon: const Icon(Icons.account_circle, size: 24),

            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('User Profile'),
                  content: const Text('Welcome to Blauplug V2!\n\nThis platform provides advanced real-time market analytics and insights.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('CLOSE'),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // ── Market Status Banner ──────────────────────────
          SliverToBoxAdapter(
            child: _MarketStatusBanner(
              mode: wsMarketStatus.mode,
              message: wsMarketStatus.message,
              nextOpen: wsMarketStatus.nextOpen,
              isLive: isLive,
            ),
          ),



          // ── Live Market Feed ──────────────────────────────
          if (isLive) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Row(
                  children: [
                    Icon(Icons.bolt, color: appColors.profit, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'LIVE MARKET FEED',
                      style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2, color: appColors.profit, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final tick = marketData.values.elementAt(index);
                    final isPositive = (tick.change ?? 0.0) >= 0;
                    final color = isPositive ? appColors.profit : appColors.loss;
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withOpacity(0.1),
                          child: Text(tick.symbol[0], style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                        ),
                        title: Text(tick.symbol, style: TextStyle(fontWeight: FontWeight.w900, color: cs.onSurface)),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('₹${tick.ltp.toStringAsFixed(2)}',
                                style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 16)),
                            Text(
                              '${(tick.changePercent ?? 0) >= 0 ? "+" : ""}${(tick.changePercent ?? 0).toStringAsFixed(2)}%',
                              style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(
                              builder: (_) => StockDetailScreen(symbol: tick.symbol, initialPrice: tick.ltp)));
                        },
                      ),
                    );
                  },
                  childCount: marketData.length,
                ),
              ),
            ),
          ]
          // ── Closed / Historical View ──────────────────────
          else
            SliverToBoxAdapter(
              child: Consumer(
                builder: (context, ref, child) {
                  final trendingAsync = ref.watch(trendingStocksProvider);
                  return trendingAsync.when(
                    loading: () => SizedBox(
                      height: 200,
                      child: Center(child: CircularProgressIndicator(color: appColors.accent)),
                    ),
                    error: (e, _) => const SizedBox(),
                    data: (stocks) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                            child: Row(
                              children: [
                                Icon(
                                  wsMarketStatus.mode == 'CLOSED' ? Icons.history : Icons.trending_up,
                                  color: appColors.textMuted,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  wsMarketStatus.mode == 'CLOSED' ? 'Last Known Prices' : 'Trending Stocks',
                                  style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1),
                                ),
                              ],
                            ),
                          ),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: stocks.length,
                            itemBuilder: (context, index) {
                              final item = stocks[index];
                              final symbol = item['symbol'] as String;
                              final ltp = double.tryParse(item['ltp']?.toString() ?? '0') ?? 0.0;
                              final change = double.tryParse(item['change_percent']?.toString() ?? '0') ?? 0.0;
                              final isPositive = change >= 0;

                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  leading: CircleAvatar(
                                    backgroundColor: appColors.accent.withOpacity(0.08),
                                    radius: 24,
                                    child: Text(symbol[0], style: TextStyle(color: appColors.accent, fontWeight: FontWeight.w900)),
                                  ),
                                  title: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(symbol, style: TextStyle(fontWeight: FontWeight.w900, color: cs.onSurface, fontSize: 16)),
                                      Text(item['sector'] ?? 'NSE',
                                          style: TextStyle(fontSize: 10, color: appColors.textMuted, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text('₹${ltp.toStringAsFixed(1)}',
                                          style: TextStyle(fontWeight: FontWeight.w900, color: cs.onSurface, fontSize: 14)),
                                      Text(
                                        '${isPositive ? '+' : ''}${change.toStringAsFixed(2)}%',
                                        style: TextStyle(
                                          color: isPositive ? appColors.profit : appColors.loss,
                                          fontSize: 11, fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  onTap: () => Navigator.push(context,
                                      MaterialPageRoute(builder: (_) => StockDetailScreen(symbol: symbol, initialPrice: ltp))),
                                ),
                              );
                            },
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _MarketStatusBanner extends StatelessWidget {
  final String mode;
  final String message;
  final String? nextOpen;
  final bool isLive;

  const _MarketStatusBanner({
    required this.mode, required this.message, this.nextOpen, required this.isLive,
  });

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color textColor;
    final IconData icon;

    switch (mode) {
      case 'LIVE':
        bgColor = context.appColors.profit.withOpacity(0.08);
        textColor = context.appColors.profit;
        icon = Icons.wifi_tethering;
        break;
      case 'PRE_MARKET':
        bgColor = Colors.orange.withOpacity(0.08);
        textColor = Colors.orange;
        icon = Icons.access_time;
        break;
      case 'CLOSED':
      default:
        bgColor = context.appColors.loss.withOpacity(0.06);
        textColor = context.appColors.loss.withOpacity(0.8);
        icon = Icons.nights_stay_outlined;
        break;
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mode == 'LIVE' ? '● LIVE' : mode == 'PRE_MARKET' ? '● PRE-MARKET' : '● MARKET CLOSED',
                  style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
                ),
                const SizedBox(height: 2),
                Text(message, style: TextStyle(color: textColor.withOpacity(0.7), fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
