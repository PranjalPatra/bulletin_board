import 'package:cloud_firestore/cloud_firestore.dart';

class Post {
  final String id;
  final String text;
  final DateTime? createdAt; // may be null immediately after write
  final String? authorUid;

  Post({required this.id, required this.text, this.createdAt, this.authorUid});

  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
      'authorUid': authorUid,
    };
  }

  static Post fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final ts = data['createdAt'] as Timestamp?;
    return Post(
      id: doc.id,
      text: data['text'] as String? ?? '',
      createdAt: ts?.toDate(),
      authorUid: data['authorUid'] as String?,
    );
  }
}
