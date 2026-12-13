import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/local/local_database.dart';
import 'data/remote/auth_service.dart';
import 'data/remote/firestore_rest_client.dart';
import 'data/repositories/culture_repository.dart';
import 'data/repositories/destination_repository.dart';
import 'data/repositories/expense_repository.dart';
import 'data/repositories/favourite_repository.dart';
import 'data/repositories/profile_repository.dart';
import 'data/repositories/trip_repository.dart';
import 'presentation/screens/splash/splash_screen.dart';
import 'providers/auth_provider.dart';
import 'providers/connectivity_provider.dart';
import 'providers/culture_provider.dart';
import 'providers/destination_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/favourite_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/sync_provider.dart';
import 'providers/trip_provider.dart';
import 'services/connectivity_service.dart';
import 'services/sync_service.dart';

/// Root widget.
///
/// 1. Creates the services/repositories ONCE (data layer).
/// 2. Registers every provider (state layer) with MultiProvider, so any
///    screen below can use context.watch / context.read.
///
/// "Proxy" providers receive other providers' values: e.g. TripProvider
/// gets the signed-in user's ID from AuthProvider, and SyncProvider gets
/// both the user and the online/offline status.
class TravelismApp extends StatefulWidget {
  const TravelismApp({super.key});

  @override
  State<TravelismApp> createState() => _TravelismAppState();
}

class _TravelismAppState extends State<TravelismApp> {
  // ---- Data layer (created once) ----
  final AuthService _authService = AuthService();
  final LocalDatabase _database = LocalDatabase();
  late final TripRepository _tripRepository = TripRepository(_database);
  late final ExpenseRepository _expenseRepository =
      ExpenseRepository(_database);
  late final FavouriteRepository _favouriteRepository =
      FavouriteRepository(_database);
  late final ProfileRepository _profileRepository =
      ProfileRepository(_database);
  late final SyncService _syncService = SyncService(
    database: _database,
    api: FirestoreRestClient(idTokenProvider: _authService.getIdToken),
    adapters: [
      _profileRepository,
      _tripRepository,
      _expenseRepository,
      _favouriteRepository,
    ],
  );

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(_authService)),
        ChangeNotifierProvider(
          create: (_) => ConnectivityProvider(ConnectivityService()),
        ),
        ChangeNotifierProvider(
          create: (_) => DestinationProvider(DestinationRepository())..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => CultureProvider(CultureRepository())..load(),
        ),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProxyProvider2<AuthProvider, ConnectivityProvider,
            SyncProvider>(
          create: (_) => SyncProvider(_syncService),
          update: (_, auth, connectivity, sync) => sync!
            ..updateContext(
              userId: auth.uid,
              isOnline: connectivity.isOnline,
            ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, TripProvider>(
          create: (context) =>
              TripProvider(_tripRepository, context.read<SyncProvider>()),
          update: (_, auth, trips) => trips!..setUser(auth.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ExpenseProvider>(
          create: (context) =>
              ExpenseProvider(_expenseRepository, context.read<SyncProvider>()),
          update: (_, auth, expenses) => expenses!..setUser(auth.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, FavouriteProvider>(
          create: (context) => FavouriteProvider(
              _favouriteRepository, context.read<SyncProvider>()),
          update: (_, auth, favourites) => favourites!..setUser(auth.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>(
          create: (context) => ProfileProvider(
            _profileRepository,
            _authService,
            context.read<SyncProvider>(),
          ),
          update: (_, auth, profile) => profile!..updateAuth(auth),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const SplashScreen(),
      ),
    );
  }
}
