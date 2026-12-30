import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderUid,
    required this.text,
    required this.sentAt,
  });

  final String id;
  final String senderUid;
  final String text;
  final DateTime? sentAt;

  factory ChatMessage.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;
    return ChatMessage(
      id: document.id,
      senderUid: data['senderUid'] as String,
      text: data['text'] as String,
      sentAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
