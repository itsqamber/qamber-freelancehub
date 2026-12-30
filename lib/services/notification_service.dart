import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_notification.dart';

class NotificationService {
  NotificationService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to access notifications.');
    return uid;
  }

  CollectionReference<Map<String, dynamic>> _items(String uid) =>
      _firestore.collection('notifications').doc(uid).collection('items');

  Stream<List<AppNotification>> watchMyNotifications() {
    final uid = _uid;
    return _items(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(AppNotification.fromDocument).toList(),
        );
  }

  Stream<int> watchUnreadCount() {
    final uid = _uid;
    return _items(uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.size);
  }

  Future<void> markAsRead(String notificationId) async {
    final uid = _uid;
    await _items(uid).doc(notificationId).update({'isRead': true});
  }

  Future<void> markAllAsRead() async {
    final uid = _uid;
    final unread = await _items(uid).where('isRead', isEqualTo: false).get();
    if (unread.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }
}
