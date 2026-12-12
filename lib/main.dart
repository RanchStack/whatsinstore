import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whats_in_store_app/config/env.dart';
import 'package:whats_in_store_app/brand/splash/brand_splash.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/results_layout.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/pages/create_product.dart';
import 'package:whats_in_store_app/pages/history_page.dart';
import 'package:whats_in_store_app/pages/app_shell.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/pages/search_page.dart';
import 'package:whats_in_store_app/pages/stock_update_page.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';

late final List<CameraDescription> globalCameras;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    globalCameras = await availableCameras();
  } catch (_) {
    globalCameras = [];
  }

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  // Ready long before anyone reaches the browse page.
  unawaited(resultsLayout.load());

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => RequestProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => LocationProvider()..load()),
      ],
      child: MainApp(),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'whatsinstore',
      theme: buildTheme(),
      // The brand splash plays over the app while it loads underneath.
      builder:
          (context, child) => SplashGate(
            signedIn: supabase.auth.currentUser != null,
            child: child!,
          ),
      initialRoute: "/",
      onGenerateRoute: (settings) {
        MaterialPageRoute? page;

        switch (settings.name) {
          case '/':
            return MaterialPageRoute(builder: (context) => const AuthGate());
          case HomePage.routeName:
            page = MaterialPageRoute(builder: (context) => const AppShell());
            break;
          case CreateProduct.routeName:
            page = MaterialPageRoute(
              builder: (context) => const CreateProduct(),
            );
            break;
          case SearchPage.routeName:
            page = MaterialPageRoute(builder: (context) => const SearchPage());
            break;
          case ProductPage.routeName:
            page = MaterialPageRoute(builder: (context) => ProductPage());
            break;
          case HistoryPage.routeName:
            page = MaterialPageRoute(builder: (context) => const HistoryPage());
            break;
          case StockUpdatePage.routeName:
            page = MaterialPageRoute(builder: (context) => StockUpdatePage());
            break;
        }

        return page;
      },
    );
  }
}
