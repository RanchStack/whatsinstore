import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/product_update_request.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/services/db.dart';

class RequestController {
  static FirebaseFirestore? _db;
  static const RequestController instance = RequestController._();
  static const tableName = 'requests';

  const RequestController._();

  Future<FirebaseFirestore> get database async {
    if (_db != null) {
      return _db!;
    }

    _db = await getDatabase();
    return _db!;
  }

  Future<UpdateRequest> createRequest(String productId, String userId) async {
    final request = UpdateRequest(
      userId: userId,
      productId: productId,
      createdDate: DateTime.now(),
      isActive: true,
    );

    final db = await database;

    final docRef = await db.collection('/$tableName').add(request.toMap());

    final docSnap = await docRef.get();

    final data = docSnap.data();
    if (data == null) {
      throw StateError('No data found in request snapshot');
    }

    await db.collection('products').doc(productId).update({
      'isRequested': true,
    });

    var tempMap = {...data, 'id': docSnap.id};

    return UpdateRequest.fromMap(tempMap);
  }

  Future<void> decativateRequest(String requestId) async {
    final db = await database;

    await db.collection('/$tableName').doc(requestId).update({'isActive': false});
  }

  Future<bool> deleteRequest(String productId, String requestId) async {
    final db = await database;

    await db.collection('/$tableName').doc(requestId).delete();

    final deletedDoc = await db.collection('/$tableName').doc(requestId).get();

    if (deletedDoc.exists) {
      return false;
    } else {
      return true;
    }
  }

  // to check if the curret user has an active request pending on the product
  Future<bool> userHasRequest(String productId, String userId) async {
    final db = await database;

    final snapshot =
        await db
            .collection('/$tableName')
            .where('userId', isEqualTo: userId)
            .where('productId', isEqualTo: productId)
            .where('isActive', isEqualTo: true)
            .get();

    if (snapshot.docs.isNotEmpty) {
      return true;
    } else {
      return false;
    }
  }

  Future<bool> hasRequest(String productId) async {
    final db = await database;

    final snapshot =
        await db
            .collection('/$tableName')
            .where('productId', isEqualTo: productId)
            .where('isActive', isEqualTo: true)
            .get();

    bool hasActiveRequest;

    if (snapshot.docs.isNotEmpty) {
      hasActiveRequest = true;
    } else {
      hasActiveRequest = false;
    }

    return hasActiveRequest;
  }

  Future<List<UpdateRequest>> getRequests(String productId) async {
    final db = await database;

    final snapshot =
        await db
            .collection('/$tableName')
            .where('productId', isEqualTo: productId)
            .where('isActive', isEqualTo: true)
            .get();

    final requests =
        snapshot.docs.map((doc) {
          final data = doc.data();
          return UpdateRequest.fromMap({...data, 'id': doc.id});
        }).toList();
    return requests;
  }

  // get the latest request to show the date on the product page
  Future<UpdateRequest?> getLatestRequest(String productId) async {
    final db = await database;

    final snapshot =
        await db
            .collection('/$tableName')
            .where('productId', isEqualTo: productId)
            .where('isActive', isEqualTo: true)
            .get();

    if (snapshot.docs.isNotEmpty) {
      List<UpdateRequest> requests =
          snapshot.docs.map((doc) {
            final data = doc.data();
            final tempMap = {...data, 'id': doc.id};
            return UpdateRequest.fromMap(tempMap);
          }).toList();

      requests.sort((a, b) => b.createdDate.compareTo(a.createdDate));

      return requests.first;
    } else {
      return null;
    }
  }

  Future<List<ProductUpdateRequest>> getRequestsByUser(String userId) async {
    final db = await database;

    final requestSnapshot =
        await db
            .collection('/$tableName')
            .where('userId', isEqualTo: userId)
            .get();

    final List<ProductUpdateRequest> requestsWithProducts = [];

    for (var requestDoc in requestSnapshot.docs) {
      final requestMap = {...requestDoc.data(), 'id': requestDoc.id};
      final request = UpdateRequest.fromMap(requestMap);

      final productDoc =
          await db.collection('/products').doc(request.productId).get();

      final productMap = {...?productDoc.data(), 'id': productDoc.id};
      final product = Product.fromMap(productMap);

      requestsWithProducts.add(
        ProductUpdateRequest(request: request, product: product),
      );
    }

    requestsWithProducts.sort((a, b) {
      final aDate =
          a.request?.updatedDate ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate =
          b.request?.updatedDate ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    return requestsWithProducts;
  }
}
