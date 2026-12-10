import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/dummy_data.dart';
import '../models/announcement.dart';
import '../models/announcement_category.dart';

/// Announcements live in the Firestore collection "announcements".
/// The screens still only talk to this provider, so they did not change.
/// Categories stay hardcoded in dummy_data.dart (seeded data, no admin UI).
class AnnouncementsProvider extends ChangeNotifier {
  AnnouncementsProvider() {
    _listen();
  }

  final _col = FirebaseFirestore.instance.collection('announcements');
  StreamSubscription? _sub;
  List<Announcement> _items = [];
  bool _seeding = false;

  bool loading = true;
  String? error;

  Timer? _timeout;

  void _listen() {
    // Slow or no internet often gives no error at all, so if nothing
    // arrives within 10 seconds, show the error screen anyway.
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 10), () {
      if (loading) {
        error = 'This is taking too long. Check your internet connection '
            'and try again.';
        loading = false;
        notifyListeners();
      }
    });

    _sub = _col.snapshots().listen((snap) {
      _timeout?.cancel();
      _items = snap.docs.map(Announcement.fromDoc).toList();
      loading = false;
      error = null;
      notifyListeners();

      // First run: fill an empty database with the dummy announcements.
      if (snap.docs.isEmpty && !snap.metadata.isFromCache) _seed();
    }, onError: (Object e) {
      _timeout?.cancel();
      error = _friendlyMessage(e);
      loading = false;
      notifyListeners();
    });
  }

  String _friendlyMessage(Object e) {
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'The database is not allowing access right now. '
              'Please tell the app admin.';
        case 'unavailable':
          return 'Cannot reach the server. Check your internet connection.';
      }
    }
    return 'Something went wrong. Please try again.';
  }

  /// Called by the Retry button.
  void retry() {
    _sub?.cancel();
    loading = true;
    _listen();
  }

  /// Fixed ids (a1..a12) so running this twice cannot create duplicates.
  Future<void> _seed() async {
    if (_seeding) return;
    _seeding = true;
    try {
      final batch = FirebaseFirestore.instance.batch();
      for (final a in dummyAnnouncements) {
        batch.set(_col.doc(a.id), a.toMap());
      }
      await batch.commit();
    } catch (_) {
      // Only administrators may write once the security rules are on.
      // The database is already filled, so this is safe to ignore.
    } finally {
      _seeding = false;
    }
  }

  List<AnnouncementCategory> get categories => dummyCategories;

  List<Announcement> get all {
    final list = List<Announcement>.of(_items);
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<Announcement> get urgent => all.where((a) => a.isUrgent).toList();

  List<Announcement> byCategory(String categoryId) =>
      all.where((a) => a.categoryId == categoryId).toList();

  int countFor(String categoryId) =>
      _items.where((a) => a.categoryId == categoryId).length;

  AnnouncementCategory categoryOf(String id) =>
      dummyCategories.firstWhere((c) => c.id == id);

  /// Admin form calls this. The snapshot listener updates the UI by itself.
  Future<void> add({
    required String title,
    required String body,
    required String categoryId,
    required bool isUrgent,
  }) {
    return _col.add(Announcement(
      id: '',
      title: title,
      body: body,
      categoryId: categoryId,
      author: 'Admin',
      date: DateTime.now(),
      isUrgent: isUrgent,
    ).toMap());
  }

  /// Admin edit. Keeps the original date and author.
  Future<void> update(
    String id, {
    required String title,
    required String body,
    required String categoryId,
    required bool isUrgent,
  }) {
    return _col.doc(id).update({
      'title': title,
      'body': body,
      'categoryId': categoryId,
      'isUrgent': isUrgent,
    });
  }

  /// Admin delete. Also removes the post's comments so none are left behind.
  Future<void> delete(String id) async {
    final comments = await _col.doc(id).collection('comments').get();
    final batch = FirebaseFirestore.instance.batch();
    for (final c in comments.docs) {
      batch.delete(c.reference);
    }
    batch.delete(_col.doc(id));
    await batch.commit();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
