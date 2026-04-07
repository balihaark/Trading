import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../config/app_theme.dart';
import '../../../providers/candle_provider.dart';

class GeminiInsightsCard extends ConsumerWidget {
  final String symbol;
  final double currentPrice;

  const GeminiInsightsCard({super.key, required this.symbol, required this.currentPrice});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aiAsync = ref.watch(aiAnalysisProvider(symbol));
    final appColors = context.appColors;
    final cs = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: appColors.surfaceHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: appColors.accent.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 5)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            // Header — brand gradient (intentionally not themed)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [appColors.accent.withOpacity(0.1), Colors.transparent],
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, color: appColors.accent, size: 18),
                  const SizedBox(width: 10),
                  Text(
                    'AI MULTI-PERIOD ANALYSIS',
                    style: TextStyle(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  _buildSignalBadge(aiAsync.asData?.value ?? '', appColors),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: aiAsync.when(
                data: (analysis) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarkdownBody(
                      data: analysis,
                      styleSheet: MarkdownStyleSheet(
                        p: TextStyle(color: cs.onSurface.withOpacity(0.8), fontSize: 13, height: 1.6),
                        h1: TextStyle(color: appColors.accent, fontSize: 16, fontWeight: FontWeight.bold),
                        h2: TextStyle(color: cs.onSurface, fontSize: 14, fontWeight: FontWeight.bold),
                        h3: TextStyle(color: cs.onSurface, fontSize: 13, fontWeight: FontWeight.bold),
                        listBullet: TextStyle(color: appColors.accent),
                        tableBorder: TableBorder.all(color: appColors.border),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Divider(color: appColors.border),
                    const SizedBox(height: 8),
                    Text(
                      'Generated using Gemini 1.5 Flash • 10m Cache',
                      style: TextStyle(color: appColors.textMuted.withOpacity(0.5), fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                loading: () => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator(color: appColors.accent, strokeWidth: 2)),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'AI Insights unavailable: $e',
                    style: TextStyle(color: appColors.textMuted, fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignalBadge(String analysis, AppColors appColors) {
    String signal = 'NEUTRAL';
    Color color = Colors.grey;

    if (analysis.toUpperCase().contains('BUY')) {
      signal = 'BUY';
      color = appColors.profit;
    } else if (analysis.toUpperCase().contains('SELL')) {
      signal = 'SELL';
      color = appColors.loss;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(signal, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10)),
    );
  }
}
