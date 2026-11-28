import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whats_in_store_app/config/env.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/pages/create_product.dart';
import 'package:whats_in_store_app/pages/history_page.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/pages/results_page.dart';
import 'package:whats_in_store_app/pages/search_page.dart';
import 'package:whats_in_store_app/pages/stock_update_page.dart';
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

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => RequestProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
      ],
      child: MainApp(),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    const themeSwatch = Colors.teal;

    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: themeSwatch.shade600,
      onPrimary: Colors.white,
      secondary: const Color.fromARGB(255, 211, 229, 219),
      onSecondary: themeSwatch.shade900,
      error: const Color(0xFF934C4C),
      onError: Colors.white,
      surface: const Color.fromARGB(255, 233, 242, 237),
      onSurface: Color.fromARGB(255, 33, 56, 53),
    );

    final roundedSquareShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );

    return MaterialApp(
      title: "What's In Store",
      theme: ThemeData(
        scaffoldBackgroundColor: colorScheme.surface,
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: colorScheme.onSurface,
          displayColor: colorScheme.onSecondary,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: colorScheme.surface,
          foregroundColor: colorScheme.onSecondary,
          elevation: 0,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: roundedSquareShape,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            iconColor: colorScheme.onPrimary,
            shape: roundedSquareShape,
            textStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.0),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            iconColor: colorScheme.onPrimary,
            textStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.0),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            iconColor: colorScheme.onPrimary,
            textStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.0),
          ),
        ),
      ),
      initialRoute: "/",
      onGenerateRoute: (settings) {
        MaterialPageRoute? page;

        switch (settings.name) {
          case '/':
            return MaterialPageRoute(builder: (context) => const AuthGate());
          case HomePage.routeName:
            page = MaterialPageRoute(builder: (context) => const HomePage());
            break;
          case CreateProduct.routeName:
            page = MaterialPageRoute(
              builder: (context) => const CreateProduct(),
            );
            break;
          case SearchPage.routeName:
            page = MaterialPageRoute(builder: (context) => const SearchPage());
            break;
          case ResultsPage.routeName:
            page = MaterialPageRoute(builder: (context) => ResultsPage());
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
