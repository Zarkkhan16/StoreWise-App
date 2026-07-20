import 'package:flutter/material.dart';
import 'screens/home.dart';
import 'screens/settings.dart';
import 'screens/location_items_screen.dart';
import 'models/loc_categories_model.dart';
import 'screens/item_details_screen.dart';
import 'screens/splash_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String home = '/home';
  static const String settings = '/settings';
  static const String locationItems = '/location_items';
  static const String itemDetailsScreen = '/item_details';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) {
        switch (settings.name) {
          case AppRoutes.splash:
            return SplashScreen();
          case AppRoutes.home:
            return HomeScreen();
          case AppRoutes.settings:
            return SettingsScreen();
          case AppRoutes.locationItems:
            final category = settings.arguments as LocationCategory;
            return LocationItemsScreen(category: category);
          case AppRoutes.itemDetailsScreen:
            final args = settings.arguments as Map<String, dynamic>;
            return ItemDetailsScreen(
              item: args['item'],
              onUpdate: args['onUpdate'],
            );
          default:
            return SplashScreen(); // Default route
        }
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeInOutCubic;

        var tween = Tween(
          begin: begin,
          end: end,
        ).chain(CurveTween(curve: curve));

        return SlideTransition(position: animation.drive(tween), child: child);
      },
      transitionDuration: Duration(milliseconds: 400),
    );
  }
}
