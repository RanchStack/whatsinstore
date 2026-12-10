class Store {
  final String id;
  final String name;
  final String city;
  final String? address;
  final bool isClaimed;

  const Store({
    required this.id,
    required this.name,
    required this.city,
    this.address,
    this.isClaimed = false,
  });

  factory Store.fromMap(Map<String, dynamic> map) {
    return Store(
      id: map['id'] as String,
      name: map['name'] as String,
      city: map['city'] as String,
      address: map['address'] as String?,
      isClaimed: (map['is_claimed'] as bool?) ?? false,
    );
  }

  /// "Name, City" or "Name, Address, City".
  String get label => [
    name,
    if (address != null && address!.isNotEmpty) address!,
    city,
  ].join(', ');
}
