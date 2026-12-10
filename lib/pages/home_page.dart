import 'package:flutter/material.dart';
import 'package:whats_in_store_app/brand/brand_palette.dart';
import 'package:whats_in_store_app/brand/logo.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/create_product.dart';
import 'package:whats_in_store_app/pages/search_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/widgets/request_tile.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  static const routeName = 'home';

  @override
  State<StatefulWidget> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<ListingRequest> _userRequests = [];
  bool isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final requestProvider = Provider.of<RequestProvider>(
      context,
      listen: false,
    );

    try {
      await userProvider.setProfile();
      await requestProvider.fetchUserRequests(userProvider.userId!);
    } catch (e) {
      _loadError = 'Could not load your account: $e';
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _refreshRequests() async {
    final messenger = ScaffoldMessenger.of(context);
    final userId = context.read<UserProvider>().userId;
    try {
      if (userId != null) {
        await context.read<RequestProvider>().refresh(userId);
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Couldn't refresh your requests.")),
      );
    }
  }

  /// A labelled group of requests, or nothing if there are none.
  List<Widget> _requestGroup(
    String label,
    bool Function(UpdateRequest) belongs,
  ) {
    final items = [
      for (final r in _userRequests)
        if (belongs(r.request)) r,
    ];
    if (items.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Text(label.toUpperCase(), style: AppText.caps()),
      ),
      for (final item in items)
        Padding(
          key: ValueKey(item.request.id),
          padding: const EdgeInsets.only(bottom: 10),
          child: RequestTile(item: item, onRequestDeleted: _deleteRequest),
        ),
    ];
  }

  Future<void> _deleteRequest() async {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Request cancelled'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SearchPage()),
    );
  }

  void _openAddProduct() {
    Provider.of<ProductProvider>(context, listen: false).clearProduct();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreateProduct()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final username = userProvider.username;
    final email = userProvider.email;
    final textTheme = Theme.of(context).textTheme;

    _userRequests =
        Provider.of<RequestProvider>(context, listen: true).userRequests;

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

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: const Border(),
        title: const SizedBox(
          height: 30,
          child: BrandLogo(
            variant: LogoVariant.horizontal,
            surface: LogoSurface.indigo,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => userProvider.signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: AppColors.primary,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              username ?? 'No Name',
                              style: textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              email ?? 'No Email',
                              style: textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit username',
                        color: AppColors.discovery,
                        icon: const Icon(Icons.edit, size: 20.0),
                        onPressed: () => _showEditUsernameDialog(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.discovery,
                            foregroundColor: AppColors.ink,
                            iconColor: AppColors.ink,
                          ),
                          onPressed: _openSearch,
                          icon: const Icon(Icons.search),
                          label: const Text('Browse'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            iconColor: Colors.white,
                            side: const BorderSide(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                          onPressed: _openAddProduct,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Product'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
              child: Text(
                'Your stock check requests',
                style: textTheme.titleMedium,
              ),
            ),
            Expanded(
              child:
                  _userRequests.isEmpty
                      ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.inventory_2_outlined,
                                size: 48,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 12),
                              const Text('No stock checks requested'),
                              const SizedBox(height: 4),
                              Text(
                                'Ask from any product page and you\'ll see answers here.',
                                textAlign: TextAlign.center,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      : RefreshIndicator(
                        onRefresh: _refreshRequests,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                          children: [
                            ..._requestGroup('Answered', (r) => r.isAnswered),
                            ..._requestGroup(
                              'Waiting for a check',
                              (r) => r.isOpen,
                            ),
                          ],
                        ),
                      ),
            ),
          ],
        ),
      ),
    );
  }
}

void _showEditUsernameDialog(BuildContext context) {
  final userProvider = Provider.of<UserProvider>(context, listen: false);
  showDialog(
    context: context,
    builder: (BuildContext context) => _EditUsernameDialog(userProvider),
  );
}

class _EditUsernameDialog extends StatefulWidget {
  const _EditUsernameDialog(this.userProvider);

  final UserProvider userProvider;

  @override
  State<_EditUsernameDialog> createState() => _EditUsernameDialogState();
}

class _EditUsernameDialogState extends State<_EditUsernameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final profile = widget.userProvider.userProfile;
    _controller = TextEditingController(text: profile?.username ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.userProvider.updateUsername(_controller.text);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      final taken = e.toString().contains('23505');
      if (mounted) {
        setState(() {
          _saving = false;
          _error = taken ? 'That username is taken' : 'Could not save: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Username'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter new username',
            errorText: _error,
          ),
          validator: validateUsername,
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
