import 'package:cloud_firestore/cloud_firestore.dart';

/// A text comment on one announcement.
/// Stored at: announcements/{announcementId}/comments/{commentId}
class Comment {
  final String id;
  final String text;
  final String authorUid; // Firebase Auth user id (used for delete permission)
  final String authorName;
  final DateTime date;

  const Comment({
    required this.id,
    required this.text,
    required this.authorUid,
    required this.authorName,
    required this.date,
  });

  factory Comment.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Comment(
      id: doc.id,
      text: d['text'] ?? '',
      authorUid: d['authorUid'] ?? '',
      // Older comments (from before accounts) only have authorId.
      authorName: d['authorName'] ?? d['authorId'] ?? 'Student',
      date: (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
