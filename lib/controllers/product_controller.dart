import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:camera/camera.dart';
import 'package:whats_in_store_app/controllers/request_controller.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/product_update_request.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/services/db.dart';

class ProductController {
  static FirebaseFirestore? _db;
  static const ProductController instance = ProductController._();
  static const tableName = 'products';

  const ProductController._();

  Future<FirebaseFirestore> get database async {
    if (_db != null) {
      return _db!;
    }

    _db = await getDatabase();
    return _db!;
  }

  // found info here : https://firebase.google.com/docs/storage/flutter/upload-files
  // info found here: https://medium.com/@bhavesh.sachala/upload-image-to-cloud-firestore-in-flutter-app-b8f92df372f4
  Future<String> uploadImage(XFile image) async {
    String fileName = DateTime.now().millisecondsSinceEpoch.toString();
    Reference storageReference = FirebaseStorage.instance.ref().child(
      'images/$fileName',
    );

    UploadTask uploadTask = storageReference.putFile(File(image.path));
    TaskSnapshot taskSnapshot = await uploadTask;
    String imageUrl = await taskSnapshot.ref.getDownloadURL();

    return imageUrl;
  }

  Future<Product> insert(Product product, XFile? image) async {
    final db = await database;

    if (image != null) {
      String imageUrl = await uploadImage(image);
      product.image = imageUrl;
    }

    final docRef = await db.collection('/$tableName').add(product.toMap());

    final docSnap = await docRef.get();

    final data = docSnap.data();
    if (data == null) {
      throw StateError('No data found in product snapshot');
    }

    var tempMap = {...data, 'id': docSnap.id};

    return Product.fromMap(tempMap);
  }

  Future<Product> update(Product product, XFile? image) async {
    final db = await database;

    if (image != null) {
      String imageUrl = await uploadImage(image);
      product.image = imageUrl;
    }

    await db.collection('/$tableName').doc(product.id).update(product.toMap());

    final requestSnapshot =
        await db
            .collection('requests')
            .where('productId', isEqualTo: product.id)
            .where('isActive', isEqualTo: true)
            .get();

    for (var doc in requestSnapshot.docs) {
      await doc.reference.update({
        'isActive': false,
        'updatedDate': DateTime.now(),
      });
    }

    final updatedDoc = await db.collection('/$tableName').doc(product.id).get();
    final updatedProduct = Product.fromMap({
      ...updatedDoc.data()!,
      'id': updatedDoc.id,
    });

    return updatedProduct;
  }

  Future<Product> isRequestedUpdate(String productId, bool isRequested) async {
    final db = await database;

    final docRef = db.collection('products').doc(productId);

    await docRef.update({'isRequested': isRequested});

    final updatedDoc = await docRef.get();
    final updatedProduct = Product.fromMap({
      ...updatedDoc.data()!,
      'id': updatedDoc.id,
    });

    return updatedProduct;
  }

  Future<List<Product>> getAllProducts() async {
    final db = await database;

    final snapshot = await db.collection('/$tableName').get();

    final products =
        snapshot.docs.map((doc) {
          final data = doc.data();
          return Product.fromMap({...data, 'id': doc.id});
        }).toList();

    return products;
  }

  // found info here: https://api.flutter.dev/flutter/dart-core/List-class.html
  Future<List<ProductUpdateRequest>> getByPartialSearch(
    String searchTerm,
    String filter,
    String sortBy,
  ) async {
    searchTerm = searchTerm.trim().toLowerCase();
    filter = filter.trim().toLowerCase();
    sortBy = sortBy.trim().toLowerCase();

    final db = await database;
    final snapshot = await db.collection('/$tableName').get();

    List<ProductUpdateRequest> productList = [];

    for (var doc in snapshot.docs) {
      final data = doc.data();
      Product product = Product.fromMap({...data, 'id': doc.id});

      UpdateRequest? request = await RequestController.instance
          .getLatestRequest(product.id!);

      productList.add(ProductUpdateRequest(product: product, request: request));
    }

    if (filter == 'store') {
      productList =
          productList
              .where((product) => product.product.store.contains(searchTerm))
              .toList();
    } else if (filter == 'name') {
      productList =
          productList
              .where((product) => product.product.name.contains(searchTerm))
              .toList();
    } else if (filter == 'city') {
      productList =
          productList
              .where((product) => product.product.city.contains(searchTerm))
              .toList();
    }

    if (sortBy == 'name') {
      productList.sort((a, b) => a.product.name.compareTo(b.product.name));
    } else if (sortBy == 'lastupdated') {
      productList.sort(
        (a, b) => b.product.lastUpdated.compareTo(a.product.lastUpdated),
      );
    } else if (sortBy == 'isrequested') {
      productList.sort((a, b) {
        if (a.product.isRequested == b.product.isRequested) return 0;
        return a.product.isRequested ? -1 : 1;
      });
    }

    return productList;
  }
}
