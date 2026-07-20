import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:storewise/screens/home.dart';
import 'package:storewise/screens/item_details_screen.dart';
import 'package:storewise/screens/splash_screen.dart';
import 'package:storewise/screens/location_items_screen.dart';
import 'package:storewise/screens/settings.dart';
import 'package:storewise/models/loc_categories_model.dart';


final router = GoRouter(
  initialLocation: '/splash',
  debugLogDiagnostics: true,
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => SplashScreen()),
    GoRoute(
      path: '/home',
      builder: (context, state) {
        final transferId = state.uri.queryParameters['transferId'];
        return HomeScreen(
          key: ValueKey(transferId),
          initialTransferId: transferId,
        );
      },
    ),
    GoRoute(
      path: '/location_items',
      builder: (context, state) {
        final category = state.extra as LocationCategory;
        return LocationItemsScreen(category: category);
      },
    ),
    GoRoute(
      path: '/item/:id',
      builder: (context, state) {
        final item = state.extra as Map<String, dynamic>;
        final stayOnDetails = item['stayOnDetails'] == true;
        return ItemDetailsScreen(
          item: item,
          onUpdate: () {},
          stayOnDetails: stayOnDetails,
        );
      },
    ),
    GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
  ],
  redirect: (context, state) async {
    // Handle deep links
    if (state.uri.scheme == 'storewise-debug' && state.uri.host == 'import') {
      final transferId =
          state.uri.pathSegments.isNotEmpty ? state.uri.pathSegments[0] : null;

      if (transferId != null) {
        // Redirect to home with transfer ID as query parameter
        return '/home?transferId=$transferId';
      }
    }

    return null;
  },
  errorBuilder:
      (context, state) =>
          Scaffold(body: Center(child: Text('Error: ${state.error}'))),
);
