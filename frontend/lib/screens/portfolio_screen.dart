import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../config/app_theme.dart';
import '../providers/portfolio_provider.dart';
import 'widgets/theme_toggle.dart';

class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final holdings = ref.watch(holdingsProvider);
    final appColors = context.appColors;
    final cs = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('BLAUPLUG', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16)),
            const Spacer(),
            Text('HOLDINGS',
                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 11, color: appColors.accent)),
          ],
        ),
        actions: const [
          ThemeToggle(),
        ],
      ),
      body: holdings.isEmpty
          ? Center(child: Text('No active holdings. Start trading!', style: TextStyle(color: appColors.textMuted)))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: holdings.length,
              itemBuilder: (context, index) {
                final holding = holdings[index];
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    title: Text(holding.symbol, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: cs.onSurface)),
                    subtitle: Text('Qty: ${holding.quantity}  •  Avg: ₹${holding.averagePrice.toStringAsFixed(2)}',
                        style: TextStyle(color: appColors.textMuted)),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Total Invested', style: TextStyle(color: appColors.textMuted, fontSize: 10)),
                        Text(currency.format(holding.quantity * holding.averagePrice), 
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: cs.onSurface)),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

