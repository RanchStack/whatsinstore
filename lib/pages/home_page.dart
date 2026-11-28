import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/create_product.dart';
import 'package:whats_in_store_app/pages/search_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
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

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final username = userProvider.username;
    final email = userProvider.email;

    _userRequests =
        Provider.of<RequestProvider>(context, listen: true).userRequests;

    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.teal)),
      );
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
                ElevatedButton(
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
      appBar: AppBar(title: const Text("What's In Store")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          username ?? 'No Name',
                          style: const TextStyle(
                            fontSize: 18.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.edit, size: 20.0),
                          onPressed: () {
                            _showEditUsernameDialog(context);
                          },
                        ),
                      ],
                    ),
                    Text(
                      email ?? 'No Email',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => userProvider.signOut(),
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign out'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 35),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => SearchPage()),
                  );
                },
                child: const Text('Browse'),
              ),
              ElevatedButton(
                onPressed: () {
                  final provider = Provider.of<ProductProvider>(
                    context,
                    listen: false,
                  );
                  provider.clearProduct();

                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => CreateProduct()),
                  );
                },
                child: const Text('Add Product'),
              ),
            ],
          ),
          SizedBox(height: 35),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey,
                      blurRadius: 5.0,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Your Stock Check Requests',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Expanded(
            child:
                _userRequests.isEmpty
                    ? Center(
                      child: Center(
                        child: const Text('No stock checks requested'),
                      ),
                    )
                    : Padding(
                      padding: EdgeInsets.all(8.0),
                      child: ListView.builder(
                        itemCount: _userRequests.length,
                        itemBuilder: (context, index) {
                          final ListingRequest requestWithProduct =
                              _userRequests[index];

                          return RequestTile(
                            item: requestWithProduct,
                            onRequestDeleted: () async {
                              await _deleteRequest();
                            },
                          );
                        },
                      ),
                    ),
          ),
        ],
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
