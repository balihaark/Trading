import 'package:hive_flutter/hive_flutter.dart';
import '../models/hive/watchlist_item.dart';
import '../models/hive/holding.dart';
import '../models/hive/transaction.dart';
import '../models/hive/user_portfolio.dart';

/// Repository for local trading data (Watchlist, Holdings, Transactions, Portfolio).
class PortfolioRepository {
  static const String watchlistBoxName = 'watchlist';
  static const String holdingsBoxName = 'holdings';
  static const String transactionsBoxName = 'transactions';
  static const String portfolioBoxName = 'portfolio';

  Future<void> init() async {
    await Hive.openBox<WatchlistItem>(watchlistBoxName);
    await Hive.openBox<Holding>(holdingsBoxName);
    await Hive.openBox<Transaction>(transactionsBoxName);
    await Hive.openBox<UserPortfolio>(portfolioBoxName);

    // Initialize portfolio if empty
    final pBox = Hive.box<UserPortfolio>(portfolioBoxName);
    if (pBox.isEmpty) {
      await pBox.add(UserPortfolio(
        virtualBalance: 1000000.0, // 10 Lakhs initial
        totalInvested: 0.0,
        createdDate: DateTime.now(),
        initialBalance: 1000000.0,
      ));
    }
  }

  // ── Watchlist ─────────────────────────────────────────────
  List<WatchlistItem> getWatchlist() {
    final box = Hive.box<WatchlistItem>(watchlistBoxName);
    return box.values.toList();
  }

  Future<void> addToWatchlist(WatchlistItem item) async {
    final box = Hive.box<WatchlistItem>(watchlistBoxName);
    await box.put(item.symbol, item);
  }

  Future<void> removeFromWatchlist(String symbol) async {
    final box = Hive.box<WatchlistItem>(watchlistBoxName);
    await box.delete(symbol);
  }

  // ── Portfolio ─────────────────────────────────────────────
  UserPortfolio getPortfolio() {
    final box = Hive.box<UserPortfolio>(portfolioBoxName);
    if (box.isEmpty) {
      return UserPortfolio(
        virtualBalance: 1000000.0,
        totalInvested: 0.0,
        createdDate: DateTime.now(),
        initialBalance: 1000000.0,
      );
    }
    return box.getAt(0)!;
  }

  Future<void> updatePortfolio(UserPortfolio portfolio) async {
    final box = Hive.box<UserPortfolio>(portfolioBoxName);
    await box.putAt(0, portfolio);
  }

  // ── Holdings ──────────────────────────────────────────────
  List<Holding> getHoldings() {
    final box = Hive.box<Holding>(holdingsBoxName);
    return box.values.toList();
  }

  Future<void> addOrUpdateHolding(Holding holding) async {
    final box = Hive.box<Holding>(holdingsBoxName);
    await box.put(holding.symbol, holding);
  }

  Future<void> removeHolding(String symbol) async {
    final box = Hive.box<Holding>(holdingsBoxName);
    await box.delete(symbol);
  }

  // ── Transactions ──────────────────────────────────────────
  List<Transaction> getTransactions() {
    final box = Hive.box<Transaction>(transactionsBoxName);
    return box.values.toList().reversed.toList();
  }

  Future<void> addTransaction(Transaction tx) async {
    final box = Hive.box<Transaction>(transactionsBoxName);
    await box.add(tx);
  }

  Future<void> clearAll() async {
    await Hive.box<WatchlistItem>(watchlistBoxName).clear();
    await Hive.box<Holding>(holdingsBoxName).clear();
    await Hive.box<Transaction>(transactionsBoxName).clear();
    await Hive.box<UserPortfolio>(portfolioBoxName).clear();
  }
}
