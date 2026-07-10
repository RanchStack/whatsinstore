import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_ui_auth/firebase_ui_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/product_update_request.dart';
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
  List<ProductUpdateRequest> _userRequests = [];
  bool isLoading = true;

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

    if (FirebaseAuth.instance.currentUser != null) {
      await userProvider.setProfile();
      await requestProvider.fetchUserRequests(userProvider.userId!);
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _deleteRequest() async {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stock update request was deleted'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<UserProvider>(context, listen: false).setProfile();
    });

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

    return Scaffold(
      appBar: AppBar(title: const Text('Home Page')),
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
                  children: [SignOutButton()],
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
                      'Your Stock Update Requests',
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
                        child: const Text("no stock updates requested"),
                      ),
                    )
                    : Padding(
                      padding: EdgeInsets.all(8.0),
                      child: ListView.builder(
                        itemCount: _userRequests.length,
                        itemBuilder: (context, index) {
                          final ProductUpdateRequest requestWithProduct =
                              _userRequests[index];

                          return RequestTile(
                            product: requestWithProduct,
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
  TextEditingController usernameController = TextEditingController();
  final userProfile =
      Provider.of<UserProvider>(context, listen: false).userProfile;

  usernameController.text = userProfile?.username ?? '';

  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text("Edit Username"),
        content: TextField(
          controller: usernameController,
          decoration: InputDecoration(hintText: 'Enter new username'),
        ),
        actions: <Widget>[
          TextButton(
            child: Text('Cancel'),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          TextButton(
            child: Text('Save'),
            onPressed: () {
              final newUsername = usernameController.text;
              if (newUsername.isNotEmpty) {
                Provider.of<UserProvider>(
                  context,
                  listen: false,
                ).updateDisplayName(newUsername);
              }
              Navigator.of(context).pop();
            },
          ),
        ],
      );
    },
  );
}
