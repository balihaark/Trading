import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/portfolio_repository.dart';
import '../data/models/hive/user_portfolio.dart';
import '../data/models/hive/holding.dart';
import '../data/models/hive/transaction.dart';

final portfolioRepositoryProvider = Provider<PortfolioRepository>((ref) {
  return PortfolioRepository();
});

/// Provider for the user's local watchlist symbols.
final watchlistProvider = StateProvider<List<String>>((ref) {
  final repo = ref.watch(portfolioRepositoryProvider);
  try {
    return repo.getWatchlist().map((e) => e.symbol).toList();
  } catch (e) {
    return [];
  }
});

/// Provider for user holdings (list of stocks owned).
final holdingsProvider = StateProvider<List<Holding>>((ref) {
  final repo = ref.watch(portfolioRepositoryProvider);
  try {
    return repo.getHoldings();
  } catch (e) {
    return [];
  }
});

/// Provider for user order history.
final transactionsProvider = StateProvider<List<Transaction>>((ref) {
  final repo = ref.watch(portfolioRepositoryProvider);
  try {
    return repo.getTransactions();
  } catch (e) {
    return [];
  }
});

/// Provider for user portfolio metrics (balance, total invested).
final userPortfolioProvider = StateProvider<UserPortfolio>((ref) {
  final repo = ref.watch(portfolioRepositoryProvider);
  return repo.getPortfolio();
});

/// Notifier to refresh local state after trades or manual updates.
class PortfolioNotifier extends StateNotifier<void> {
  final Ref ref;
  PortfolioNotifier(this.ref) : super(null);

  void refresh() {
    final repo = ref.read(portfolioRepositoryProvider);
    // Refresh all local boxes
    ref.read(watchlistProvider.notifier).state = repo.getWatchlist().map((e) => e.symbol).toList();
    ref.read(holdingsProvider.notifier).state = repo.getHoldings();
    ref.read(transactionsProvider.notifier).state = repo.getTransactions();
    ref.read(userPortfolioProvider.notifier).state = repo.getPortfolio();
  }
}

final portfolioNotifierProvider = StateNotifierProvider<PortfolioNotifier, void>((ref) {
  return PortfolioNotifier(ref);
});
