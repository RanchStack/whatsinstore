import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  String? id;
  String name;
  String? image;
  String store;
  String city;
  String? brand;
  String? description;
  String? size;
  String? color;
  String? flavor;
  double? price;
  String? stockLevel;
  int? quantity;
  DateTime lastUpdated;
  bool isRequested;

  Product({
    this.id,
    required this.name,
    this.image,
    required this.store,
    required this.city,
    this.brand,
    this.description,
    this.size,
    this.color,
    this.flavor,
    this.price,
    this.stockLevel,
    this.quantity,
    required this.lastUpdated,
    this.isRequested = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'image': image,
      'store': store,
      'city': city,
      'brand': brand,
      'description': description,
      'size': size,
      'color': color,
      'price': price,
      'flavor': flavor,
      'stockLevel': stockLevel,
      'quantity': quantity,
      'isRequested' : isRequested,
      'lastUpdated' : lastUpdated,
    };
  }

  factory Product.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      throw StateError('Cannot retrieve product');
    }
    return Product(
      id: map['id'],
      name: map['name'],
      image: map['image'],
      store: map['store'],
      city: map['city'],
      brand: map['brand'],
      description: map['description'],
      size: map['size'],
      color: map['color'],
      flavor: map['flavor'],
      price: (map['price'] as num?)?.toDouble(),
      stockLevel: map['stockLevel'],
      quantity: map['quantity'] as int?,
      lastUpdated: (map['lastUpdated'] as Timestamp).toDate(),
      isRequested: (map['isRequested'] as bool?) ?? false,
    );
  }
}
