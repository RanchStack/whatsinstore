import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/pages/create_product.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/pages/profile_page.dart';
import 'package:whats_in_store_app/pages/requests_page.dart';
import 'package:whats_in_store_app/pages/search_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/theme.dart';

enum AppTab { home, browse, requests, profile }

/// The signed-in app: Home, Browse and Profile tabs, with a button in the
/// middle of the bar for adding a product. Loads the person's profile and
/// stock checks first.
class AppShell extends StatefulWidget {
  /// The tab to start on (tests).
  final AppTab initialTab;

  const AppShell({this.initialTab = AppTab.home, super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late AppTab _tab = widget.initialTab;

  /// Tabs are built the first time they're opened, then kept as they were.
  late final Set<AppTab> _opened = {_tab};

  /// A search for Browse to run, from Home's "near you" counts.
  final _browse = ValueNotifier<ProductQuery?>(null);
  bool isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final userProvider = context.read<UserProvider>();
    final requestProvider = context.read<RequestProvider>();
    try {
      unawaited(requestProvider.loadSeen());
      await userProvider.setProfile();
      await requestProvider.fetchUserRequests(userProvider.userId!);
    } catch (e) {
      _loadError = 'Could not load your account: $e';
    }
    if (mounted) setState(() => isLoading = false);
  }

  @override
  void dispose() {
    _browse.dispose();
    super.dispose();
  }

  void _openBrowse(ProductQuery query) {
    _browse.value = query;
    _open(AppTab.browse);
  }

  void _open(AppTab tab) {
    if (tab == AppTab.requests || _tab == AppTab.requests) {
      // Looking at the list (or leaving it) counts as seeing the answers.
      context.read<RequestProvider>().markSeen();
    }
    _show(tab);
  }

  void _show(AppTab tab) => setState(() {
    _tab = tab;
    _opened.add(tab);
  });

  void _addProduct() {
    context.read<ProductProvider>().clearProduct();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreateProduct()),
    );
  }

  Widget _page(AppTab tab) => switch (tab) {
    AppTab.home => HomePage(
      onOpenProfile: () => _open(AppTab.profile),
      onBrowse: _openBrowse,
      onOpenRequests: () => _open(AppTab.requests),
    ),
    AppTab.requests => const RequestsPage(),
    AppTab.browse => SearchPage(showAddButton: false, requests: _browse),
    AppTab.profile => const ProfilePage(),
  };

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_loadError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_loadError!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      isLoading = true;
                      _loadError = null;
                    });
                    _initializeData();
                  },
                  child: const Text('Try again'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => supabase.auth.signOut(),
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // The bar's slots: Home, Browse, Add (an action, not a tab), Requests,
    // Profile.
    const addSlot = 2;
    final selected = switch (_tab) {
      AppTab.home => 0,
      AppTab.browse => 1,
      AppTab.requests => 3,
      AppTab.profile => 4,
    };
    final answers = context.watch<RequestProvider>().unseenAnswers;

    // Back on another tab returns to Home before leaving the app.
    return PopScope(
      canPop: _tab == AppTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _open(AppTab.home);
      },
      child: Scaffold(
        body: IndexedStack(
          index: AppTab.values.indexOf(_tab),
          children: [
            for (final tab in AppTab.values)
              _opened.contains(tab) ? _page(tab) : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: NavigationBar(
            selectedIndex: selected,
            onDestinationSelected:
                (i) => switch (i) {
                  0 => _open(AppTab.home),
                  1 => _open(AppTab.browse),
                  addSlot => _addProduct(),
                  3 => _open(AppTab.requests),
                  _ => _open(AppTab.profile),
                },
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'Browse',
              ),
              NavigationDestination(
                tooltip: 'Add product',
                icon: Container(
                  // The same height as the selected-tab highlight, so the labels line up.
                  width: 52,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.discovery,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.add_rounded, color: AppColors.ink),
                ),
                label: 'Add',
              ),
              NavigationDestination(
                tooltip:
                    answers == 0
                        ? 'Requests'
                        : 'Requests, $answers new ${answers == 1 ? 'answer' : 'answers'}',
                icon: Badge(
                  isLabelVisible: answers > 0,
                  backgroundColor: AppColors.availability,
                  textColor: AppColors.ink,
                  label: Text('$answers'),
                  child: const Icon(Icons.query_stats),
                ),
                label: 'Requests',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
