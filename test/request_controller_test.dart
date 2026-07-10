// Struggling to make the firebase mocks work 
// - I have taken a method from my Request Controller and modified it so we can test if the logic returns what I expected.

// Future<UpdateRequest?> getLatestRequest(String productId) async {
//   final db = await database;

//   final snapshot =
//       await db
//           .collection('/$tableName')
//           .where('productId', isEqualTo: productId)
//           .where('isActive', isEqualTo: true)
//           .get();

//   if (snapshot.docs.isNotEmpty) {
//     List<UpdateRequest> requests =
//         snapshot.docs.map((doc) {
//           final data = doc.data();
//           final tempMap = {...data, 'id': doc.id};
//           return UpdateRequest.fromMap(tempMap);
//         }).toList();

//     requests.sort((a, b) => b.createdDate.compareTo(a.createdDate));

//     return requests.first;
//   } else {
//     return null;
//   }
// }

import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/models/update_request.dart';

UpdateRequest? getLatestRequestFromList(List<UpdateRequest> requests) {
  final activeRequests = requests.where((r) => r.isActive).toList();

  if (activeRequests.isNotEmpty) {
    activeRequests.sort((a, b) => b.createdDate.compareTo(a.createdDate));
    return activeRequests.first;
  }
  return null;
}

void main() {
  late UpdateRequest request1;
  late UpdateRequest request2;
  late UpdateRequest request3;
  late List<UpdateRequest> requestList;

  setUp(() {
    request1 = UpdateRequest(
      id: 'xYz123AbCdEf456GhIjK',
      productId: 'product1',
      isActive: true,
      createdDate: DateTime(2025, 3, 1),
      userId: 'user1',
    );

    request2 = UpdateRequest(
      id: 'MnOp789QrStUv012WxYz',
      productId: 'product1',
      isActive: false,
      createdDate: DateTime(2025, 4, 1),
      userId: 'user2',
    );

    request3 = UpdateRequest(
      id: 'aBcDeFgHiJkLmNoPqRsT',
      productId: 'product1',
      isActive: true,
      createdDate: DateTime(2025, 3, 31),
      userId: 'user3',
    );

    requestList = [request1, request2, request3];
  });

  test('Request Controller returns the most recent, active request', () {
    final result = getLatestRequestFromList(requestList);

    expect(result, isNotNull);
    expect(result!.id, equals('aBcDeFgHiJkLmNoPqRsT'));
    expect(result.userId, equals('user3'));
  });

  test('Returns no request if it is not active', () {
    List<UpdateRequest> nullRequestList = [
      UpdateRequest(
        id: 'MnOp789QrStUv012WxYz',
        productId: 'product1',
        isActive: false,
        createdDate: DateTime(2025, 4, 1),
        userId: 'user2',
      ),
    ];
    final result = getLatestRequestFromList(nullRequestList);

    expect(result, isNull);
  });
}
