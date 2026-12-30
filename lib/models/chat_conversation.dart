import 'package:cloud_firestore/cloud_firestore.dart';

class ChatConversation {
  static String idFor({required String jobId, required String freelancerUid}) {
    return '$jobId~$freelancerUid';
  }

  static String legacyIdFor({
    required String jobId,
    required String freelancerUid,
  }) => '${jobId}_$freelancerUid';

  const ChatConversation({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.clientUid,
    required this.freelancerUid,
    required this.participantUids,
    required this.lastMessage,
    required this.lastMessageId,
    required this.lastMessageAt,
    required this.updatedAt,
  });

  final String id;
  final String jobId;
  final String jobTitle;
  final String clientUid;
  final String freelancerUid;
  final List<String> participantUids;
  final String lastMessage;
  final String lastMessageId;
  final DateTime? lastMessageAt;
  final DateTime? updatedAt;

  factory ChatConversation.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;
    return ChatConversation(
      id: document.id,
      jobId: data['jobId'] as String,
      jobTitle: data['jobTitle'] as String,
      clientUid: data['clientUid'] as String,
      freelancerUid: data['freelancerUid'] as String,
      participantUids: (data['participantUids'] as List).cast<String>(),
      lastMessage: data['lastMessage'] as String,
      lastMessageId: data['lastMessageId'] as String,
      lastMessageAt: (data['lastMessageAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
