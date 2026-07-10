import 'package:cloud_firestore/cloud_firestore.dart';

class UpdateRequest {
  String? id;
  String userId;
  String? productId;
  DateTime createdDate;
  DateTime? updatedDate;
  bool isActive;

  UpdateRequest({
    this.id,
    required this.userId,
    required this.productId,
    required this.createdDate,
    this.updatedDate,
    required this.isActive,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'productId': productId,
      'createdDate': createdDate,
      'updatedDate': updatedDate,
      'isActive': isActive,
    };
  }

  factory UpdateRequest.fromMap(Map<String, dynamic> map) {
    return UpdateRequest(
      id: map['id'],
      userId: map['userId'],
      productId: map['productId'],
      createdDate: (map['createdDate'] as Timestamp).toDate(),
      updatedDate: map['updatedDate'] != null
        ? (map['updatedDate'] as Timestamp).toDate()
        : null,
      isActive: map['isActive'] ?? true,
    );
  }
}
