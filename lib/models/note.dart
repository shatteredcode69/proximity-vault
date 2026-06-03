import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a single text note stored in Firestore.
class Note {
  final String noteId;
  final String title;
  final String content;
  final DateTime createdAt;
  final String ownerId;

  const Note({
    required this.noteId,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.ownerId,
  });

  /// Creates a [Note] from a Firestore document snapshot.
  factory Note.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Note(
      noteId: doc.id,
      title: data['title'] as String? ?? '',
      content: data['content'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      ownerId: data['ownerId'] as String? ?? '',
    );
  }

  /// Converts this note to a Firestore-compatible map.
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'content': content,
      'createdAt': Timestamp.fromDate(createdAt),
      'ownerId': ownerId,
    };
  }

  /// Returns a copy with optional field overrides.
  Note copyWith({
    String? noteId,
    String? title,
    String? content,
    DateTime? createdAt,
    String? ownerId,
  }) {
    return Note(
      noteId: noteId ?? this.noteId,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      ownerId: ownerId ?? this.ownerId,
    );
  }
}
