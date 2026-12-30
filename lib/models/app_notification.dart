import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType { proposalReceived, proposalAccepted, proposalRejected, messageReceived }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.recipientUid,
    required this.referenceId,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final String recipientUid;

  /// The ID of the related document: jobId for proposals, chatId for messages.
  final String referenceId;
  final bool isRead;
  final DateTime? createdAt;

  factory AppNotification.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;
    return AppNotification(
      id: document.id,
      type: NotificationType.values.byName(data['type'] as String),
      title: data['title'] as String,
      body: data['body'] as String,
      recipientUid: data['recipientUid'] as String,
      referenceId: data['referenceId'] as String,
      isRead: data['isRead'] as bool,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  static Map<String, Object?> toFirestore({
    required NotificationType type,
    required String title,
    required String body,
    required String recipientUid,
    required String referenceId,
  }) => {
    'type': type.name,
    'title': title,
    'body': body,
    'recipientUid': recipientUid,
    'referenceId': referenceId,
    'isRead': false,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
