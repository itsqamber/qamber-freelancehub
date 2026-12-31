import 'package:freelancehub/models/chat_conversation.dart';
import 'package:freelancehub/services/chat_service.dart';
import 'package:flutter_test/flutter_test.dart';

ChatConversation _conversation({
  required String id,
  required String clientUid,
  required String freelancerUid,
  DateTime? updatedAt,
  List<String>? participantUids,
}) {
  return ChatConversation(
    id: id,
    jobId: 'job-$id',
    jobTitle: 'Job $id',
    clientUid: clientUid,
    freelancerUid: freelancerUid,
    participantUids: participantUids ?? [clientUid, freelancerUid],
    lastMessage: '',
    lastMessageId: '',
    lastMessageAt: null,
    updatedAt: updatedAt,
  );
}

void main() {
  group('ChatService participant filtering (defense in depth)', () {
    test(
      'returns only conversations containing the current user, newest first',
      () {
        const current = 'user-1';
        final conversations = [
          _conversation(
            id: 'old',
            clientUid: current,
            freelancerUid: 'freelancer-1',
            updatedAt: DateTime.fromMillisecondsSinceEpoch(100),
          ),
          _conversation(
            id: 'other',
            clientUid: 'user-2',
            freelancerUid: 'freelancer-2',
            updatedAt: DateTime.fromMillisecondsSinceEpoch(300),
          ),
          _conversation(
            id: 'new',
            clientUid: 'user-3',
            freelancerUid: current,
            updatedAt: DateTime.fromMillisecondsSinceEpoch(200),
          ),
        ];

        final result = ChatService.filterAndSortForUser(conversations, current);

        expect(result.map((c) => c.id), ['new', 'old']);
      },
    );

    test('excludes a conversation whose participantUids lack the current user', () {
      const current = 'user-1';
      final conversations = [
        // Matches the clientUid query field, but the authoritative participant
        // list does not include the current user, so it must be filtered out.
        _conversation(
          id: 'inconsistent',
          clientUid: current,
          freelancerUid: 'freelancer-1',
          participantUids: ['freelancer-1'],
        ),
      ];

      expect(ChatService.filterAndSortForUser(conversations, current), isEmpty);
    });

    test('returns empty when the current user is not a participant', () {
      final conversations = [
        _conversation(
          id: 'a',
          clientUid: 'user-2',
          freelancerUid: 'freelancer-2',
        ),
        _conversation(
          id: 'b',
          clientUid: 'user-3',
          freelancerUid: 'freelancer-3',
        ),
      ];

      expect(
        ChatService.filterAndSortForUser(conversations, 'user-1'),
        isEmpty,
      );
    });

    test('returns empty for an empty conversation list', () {
      expect(ChatService.filterAndSortForUser([], 'user-1'), isEmpty);
    });

    test('throws for an unauthenticated user (no uid)', () {
      expect(
        () => ChatService.requireUid(null),
        throwsA(isA<ChatServiceException>()),
      );
    });

    test('returns the uid when authenticated', () {
      expect(ChatService.requireUid('user-1'), 'user-1');
    });
  });
}
