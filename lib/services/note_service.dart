import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/note.dart';

/// Firestore CRUD operations for user notes.
class NoteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _notesCollection =>
      _firestore.collection('notes');

  /// Real-time stream of notes for a specific user, newest first.
  Stream<List<Note>> watchNotes(String ownerId) {
    return _notesCollection
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map(
          (snapshot) {
            final notes = snapshot.docs.map(Note.fromFirestore).toList();
            // Sort by createdAt in memory to avoid composite index requirement
            notes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return notes;
          },
        );
  }

  /// Creates a new note owned by [ownerId].
  Future<void> createNote({
    required String ownerId,
    required String title,
    required String content,
  }) async {
    await _notesCollection.add({
      'title': title.trim(),
      'content': content.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'ownerId': ownerId,
    });
  }

  /// Updates an existing note (only if it belongs to [ownerId]).
  Future<void> updateNote({
    required String noteId,
    required String ownerId,
    required String title,
    required String content,
  }) async {
    final doc = await _notesCollection.doc(noteId).get();
    if (!doc.exists || doc.data()?['ownerId'] != ownerId) {
      throw Exception('Note not found or access denied.');
    }

    await _notesCollection.doc(noteId).update({
      'title': title.trim(),
      'content': content.trim(),
    });
  }

  /// Deletes a note (only if it belongs to [ownerId]).
  Future<void> deleteNote({
    required String noteId,
    required String ownerId,
  }) async {
    final doc = await _notesCollection.doc(noteId).get();
    if (!doc.exists || doc.data()?['ownerId'] != ownerId) {
      throw Exception('Note not found or access denied.');
    }

    await _notesCollection.doc(noteId).delete();
  }
}
