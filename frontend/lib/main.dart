import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'config/app_theme.dart';
import 'providers/theme_provider.dart';

import 'data/models/hive/watchlist_item.dart';
import 'data/models/hive/holding.dart';
import 'data/models/hive/transaction.dart';
import 'data/models/hive/user_portfolio.dart';
import 'data/repositories/portfolio_repository.dart';
import 'providers/portfolio_provider.dart';

import 'screens/main_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  
  // Register all Hive Adapters
  Hive.registerAdapter(WatchlistItemAdapter());
  Hive.registerAdapter(HoldingAdapter());
  Hive.registerAdapter(TransactionAdapter());
  Hive.registerAdapter(UserPortfolioAdapter());

  final repo = PortfolioRepository();
  await repo.init();

  runApp(
    ProviderScope(
      overrides: [
        portfolioRepositoryProvider.overrideWithValue(repo),
      ],
      child: const BlauplugTradingApp(),
    ),
  );
}

class BlauplugTradingApp extends ConsumerWidget {
  const BlauplugTradingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Blauplug V2',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: auth.isAuthenticated ? const MainScreen() : const LoginScreen(),
    );
  }
}
