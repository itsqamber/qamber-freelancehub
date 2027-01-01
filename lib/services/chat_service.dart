import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/account_type.dart';
import '../models/app_notification.dart';
import '../models/chat_conversation.dart';
import '../models/chat_message.dart';

class ChatService {
  ChatService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  String get _uid => requireUid(_auth.currentUser?.uid);

  /// Returns [uid] or throws [ChatServiceException] when the user is not signed
  /// in. Extracted as a pure helper so the unauthenticated guard can be
  /// unit-tested without a live Firebase Auth instance.
  static String requireUid(String? uid) {
    if (uid == null) {
      throw const ChatServiceException('Sign in to open a conversation.');
    }
    return uid;
  }

  static String describeErrorForDebug(Object error) {
    if (error is FirebaseException) {
      return '${error.code}: ${error.message}';
    }
    return '${error.runtimeType}: $error';
  }

  // ignore: avoid_print
  static void _debugChat(String message) => print('[chat] $message');

  CollectionReference<Map<String, dynamic>> get _chats =>
      _firestore.collection('chats');

  Future<AccountType> _accountType() async {
    final user = await _firestore.collection('users').doc(_uid).get();
    final value = user.data()?['accountType'];
    for (final type in AccountType.values) {
      if (value == type.name) return type;
    }
    throw const ChatServiceException(
      'Your account type could not be verified.',
    );
  }

  Stream<List<ChatConversation>> watchMyChats() {
    final uid = _uid;
    return Stream.fromFuture(_accountType()).asyncExpand((accountType) {
      final participantField = accountType == AccountType.client
          ? 'clientUid'
          : 'freelancerUid';
      return _chats
          .where(participantField, isEqualTo: uid)
          .snapshots()
          .map(
            (snapshot) => filterAndSortForUser(
              snapshot.docs.map(ChatConversation.fromDocument).toList(),
              uid,
            ),
          );
    });
  }

  /// Defense-in-depth: returns only conversations whose [participantUids]
  /// include [uid], ordered by most recent update. The Firestore query still
  /// constrains by clientUid/freelancerUid; this ensures a conversation is only
  /// returned when the current user is explicitly a participant. Firestore
  /// Security Rules remain the primary authorization boundary.
  static List<ChatConversation> filterAndSortForUser(
    List<ChatConversation> conversations,
    String uid,
  ) {
    final filtered = conversations
        .where((conversation) => conversation.participantUids.contains(uid))
        .toList();
    filtered.sort(
      (a, b) => (b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
    );
    return filtered;
  }

  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(ChatMessage.fromDocument).toList(),
        );
  }

  Future<ChatConversation> openChat({
    required String jobId,
    required String freelancerUid,
  }) async {
    _debugChat('openChat: start');
    final uid = _uid;
    final accountType = await _accountType();
    _debugChat('openChat: accountType=${accountType.name}');
    if (accountType == AccountType.freelancer && uid != freelancerUid) {
      throw const ChatServiceException(
        'You can only open your own accepted proposal conversations.',
      );
    }

    final jobReference = _firestore.collection('jobs').doc(jobId);
    final proposalReference = jobReference
        .collection('proposals')
        .doc(freelancerUid);
    final chatReference = _chats.doc(
      ChatConversation.idFor(jobId: jobId, freelancerUid: freelancerUid),
    );
    final initialJob = await jobReference.get();
    final initialProposal = await proposalReference.get();
    if (!initialJob.exists ||
        initialProposal.data()?['status'] != 'accepted' ||
        initialProposal.data()?['jobId'] != jobId ||
        initialProposal.data()?['freelancerId'] != freelancerUid) {
      throw const ChatServiceException(
        'Chat is available only for an accepted proposal.',
      );
    }
    final initialClientUid = initialJob.data()?['clientId'];
    if (initialClientUid is! String ||
        (accountType == AccountType.client && uid != initialClientUid)) {
      throw const ChatServiceException(
        'You are not a participant in this conversation.',
      );
    }

    final legacyChatId = ChatConversation.legacyIdFor(
      jobId: jobId,
      freelancerUid: freelancerUid,
    );
    _debugChat('openChat: initial reads and participant checks passed');
    if (legacyChatId != chatReference.id) {
      _debugChat('openChat: legacy lookup');
      try {
        final legacyChat = await _chats.doc(legacyChatId).get();
        final legacyData = legacyChat.data();
        if (legacyData?['jobId'] == jobId &&
            legacyData?['freelancerUid'] == freelancerUid &&
            legacyData?['clientUid'] == initialClientUid) {
          return ChatConversation.fromDocument(legacyChat);
        }
      } on FirebaseException catch (error) {
        _debugChat('openChat: legacy lookup failed: ${error.code}');
        if (error.code != 'permission-denied') rethrow;
      }
    }

    _debugChat('openChat: transaction start');
    final stopwatch = Stopwatch()..start();
    try {
      final conversation = await _firestore.runTransaction((transaction) async {
        _debugChat('openChat: transaction callback entered');
        final job = await transaction.get(jobReference);
        _debugChat('openChat: job read done exists=${job.exists}');
        final proposal = await transaction.get(proposalReference);
        _debugChat('openChat: proposal read done exists=${proposal.exists} status=${proposal.data()?['status']}');
        if (!job.exists ||
            proposal.data()?['status'] != 'accepted' ||
            proposal.data()?['jobId'] != jobId ||
            proposal.data()?['freelancerId'] != freelancerUid) {
          _debugChat('openChat: transaction validation failed (accepted proposal)');
          throw const ChatServiceException(
            'Chat is available only for an accepted proposal.',
          );
        }

        final clientUid = job.data()?['clientId'];
        _debugChat('openChat: clientUid=$clientUid');
        if (clientUid is! String ||
            (accountType == AccountType.client && uid != clientUid)) {
          _debugChat('openChat: transaction validation failed (participant)');
          throw const ChatServiceException(
            'You are not a participant in this conversation.',
          );
        }

        final existing = await transaction.get(chatReference);
        _debugChat('openChat: chat read done exists=${existing.exists}');
        if (existing.exists) {
          _debugChat('openChat: returning existing conversation');
          return ChatConversation.fromDocument(existing);
        }

        final now = Timestamp.now();
        final conversation = ChatConversation(
          id: chatReference.id,
          jobId: jobId,
          jobTitle: job.data()?['title'] as String,
          clientUid: clientUid,
          freelancerUid: freelancerUid,
          participantUids: [clientUid, freelancerUid],
          lastMessage: '',
          lastMessageId: '',
          lastMessageAt: now.toDate(),
          updatedAt: now.toDate(),
        );
        _debugChat('openChat: writing new chat doc');
        transaction.set(chatReference, {
          'jobId': conversation.jobId,
          'jobTitle': conversation.jobTitle,
          'clientUid': conversation.clientUid,
          'freelancerUid': conversation.freelancerUid,
          'participantUids': conversation.participantUids,
          'idVersion': 2,
          'lastMessage': '',
          'lastMessageId': '',
          'lastMessageAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        _debugChat('openChat: transaction callback completed');
        return conversation;
      });
      _debugChat('openChat: runTransaction completed in ${stopwatch.elapsedMilliseconds}ms');
      return conversation;
    } catch (error) {
      _debugChat('openChat: runTransaction failed after ${stopwatch.elapsedMilliseconds}ms: ${describeErrorForDebug(error)}');
      rethrow;
    }
  }

  Future<void> sendMessage({
    required String chatId,
    required String text,
  }) async {
    final uid = _uid;
    final trimmedText = text.trim();
    if (trimmedText.isEmpty || trimmedText.length > 5000) {
      throw const ChatServiceException(
        'Enter a message of 1 to 5,000 characters.',
      );
    }

    final chatReference = _chats.doc(chatId);
    final jobReference = _firestore.collection('jobs');
    await _firestore.runTransaction((transaction) async {
      final chat = await transaction.get(chatReference);
      if (!chat.exists) {
        throw const ChatServiceException('This conversation is unavailable.');
      }
      final data = chat.data()!;
      final jobId = data['jobId'] as String;
      final freelancerUid = data['freelancerUid'] as String;
      final job = await transaction.get(jobReference.doc(jobId));
      final proposal = await transaction.get(
        jobReference.doc(jobId).collection('proposals').doc(freelancerUid),
      );
      if (!job.exists ||
          job.data()?['clientId'] != data['clientUid'] ||
          proposal.data()?['status'] != 'accepted' ||
          proposal.data()?['jobId'] != jobId ||
          proposal.data()?['freelancerId'] != freelancerUid ||
          (uid != data['clientUid'] && uid != freelancerUid)) {
        throw const ChatServiceException(
          'You are not allowed to send messages in this conversation.',
        );
      }

      final messageReference = chatReference.collection('messages').doc();
      transaction.set(messageReference, {
        'senderUid': uid,
        'text': trimmedText,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(chatReference, {
        'lastMessage': trimmedText,
        'lastMessageId': messageReference.id,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final recipientUid = uid == data['clientUid']
          ? data['freelancerUid'] as String
          : data['clientUid'] as String;
      final notifReference = _firestore
          .collection('notifications')
          .doc(recipientUid)
          .collection('items')
          .doc('msg_${chatId}_${messageReference.id}');
      transaction.set(notifReference, AppNotification.toFirestore(
        type: NotificationType.messageReceived,
        title: 'New message',
        body: trimmedText.length > 80
            ? '${trimmedText.substring(0, 80)}…'
            : trimmedText,
        recipientUid: recipientUid,
        referenceId: chatId,
      ));
    });
  }
}

class ChatServiceException implements Exception {
  const ChatServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
