import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/pages/results_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  static const routeName = 'search';

  @override
  State<StatefulWidget> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _searchTermController = TextEditingController();
  String _filterBy = 'name';
  String _sortBy = 'name';
  bool isLoading = false;

  @override
  void dispose() {
    _searchTermController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    final searchTerm = _searchTermController.text;
    final provider = Provider.of<ProductProvider>(context, listen: false);
    provider.fetchProducts(searchTerm, _filterBy, _sortBy);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Page'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (context) => const HomePage()));
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showFilterDialog(context);
        },
        tooltip: 'Filter & Sort',
        child: const Icon(Icons.filter_list),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            TextField(
              controller: _searchTermController,
              decoration: const InputDecoration(
                labelText: 'Search',
                hintText: 'Enter a search term',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await _performSearch();

                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => ResultsPage()),
                  );
                }
              },
              child: const Text('Search'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterDialog(BuildContext context) {
    final Map<String, String> filterOptions = {
      'name': 'Name',
      'store': 'Store',
      'city': 'City',
    };
    final Map<String, String> sortOptions = {
      'name': 'Name',
      'lastUpdate': 'Last Updated',
      'isRequested': 'Active Request',
    };

    // used assignment 3 code and info here: https://api.flutter.dev/flutter/material/RadioListTile-class.html
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          content: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Filter by:'),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children:
                          filterOptions.entries
                              .map(
                                (option) => RadioListTile<String>(
                                  title: Text(option.value),
                                  value: option.key,
                                  groupValue: _filterBy,
                                  onChanged: (value) {
                                    setState(() {
                                      _filterBy = value!;
                                    });
                                  },
                                  contentPadding: EdgeInsets.zero,
                                ),
                              )
                              .toList(),
                    ),
                    const Divider(),
                    const Text('Sort by:'),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children:
                          sortOptions.entries
                              .map(
                                (option) => RadioListTile<String>(
                                  title: Text(option.value),
                                  value: option.key,
                                  groupValue: _sortBy,
                                  onChanged: (value) {
                                    setState(() {
                                      _sortBy = value!;
                                    });
                                  },
                                  contentPadding: EdgeInsets.zero,
                                ),
                              )
                              .toList(),
                    ),
                  ],
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('close'),
            ),
          ],
        );
      },
    );
  }
}
