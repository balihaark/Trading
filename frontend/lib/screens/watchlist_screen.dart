import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_theme.dart';

import '../providers/portfolio_provider.dart';
import '../providers/candle_provider.dart';
import 'main_screen.dart';
import 'stock_detail_screen.dart';
import 'widgets/theme_toggle.dart';

class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watchlist = ref.watch(watchlistProvider);
    final ws = ref.watch(websocketProvider);
    final marketData = ws.ticks;
    final snapshotList = ref.watch(marketSnapshotProvider).value ?? [];
    final snapshotMap = { for (var item in snapshotList) item['symbol'] as String: item };
    final appColors = context.appColors;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('BLAUPLUG', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16)),
            const Spacer(),
            Text('WATCHLIST',
                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 11, color: appColors.accent)),
          ],
        ),
        actions: const [
          ThemeToggle(),
        ],
      ),
      body: watchlist.isEmpty
          ? Center(child: Text('Watchlist is empty.', style: TextStyle(color: appColors.textMuted)))

          : ListView.builder(
              itemCount: watchlist.length,
              itemBuilder: (context, index) {
                final symbol = watchlist[index];
                final tick = marketData[symbol];

                if (tick == null) {
                  final snapItem = snapshotMap[symbol];
                  if (snapItem == null) {
                    return ListTile(
                      title: Text(symbol, style: TextStyle(color: cs.onSurface)),
                      subtitle: Text('Waiting for data...', style: TextStyle(color: appColors.textMuted)),
                    );
                  }
                  
                  final ltp = double.tryParse(snapItem['ltp']?.toString() ?? '0') ?? 0.0;
                  
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      title: Text(symbol, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: cs.onSurface)),
                      subtitle: const Text('LAST SNAPSHOT', style: TextStyle(fontSize: 9, color: Colors.orange, fontWeight: FontWeight.bold)),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('₹${ltp.toStringAsFixed(2)}',
                              style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.bold, fontSize: 18)),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(context,
                            MaterialPageRoute(builder: (_) => StockDetailScreen(symbol: symbol, initialPrice: ltp)));
                      },
                    ),
                  );
                }


                final isPositive = (tick.change ?? 0.0) >= 0;
                final color = isPositive ? appColors.profit : appColors.loss;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    title: Text(symbol, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: cs.onSurface)),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('₹${tick.ltp.toStringAsFixed(2)}',
                            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
                        Text('${isPositive ? '+' : ''}${(tick.changePercent ?? 0.0).toStringAsFixed(2)}%',
                            style: TextStyle(color: color, fontSize: 14)),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => StockDetailScreen(symbol: symbol, initialPrice: tick.ltp)));
                    },
                  ),
                );
              },
            ),
    );
  }
}
