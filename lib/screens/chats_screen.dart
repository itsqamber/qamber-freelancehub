import 'package:cloud_firestore/cloud_firestore.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/chat_conversation.dart';
import '../services/chat_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import 'chat_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  final _service = ChatService();
  late Stream<List<ChatConversation>> _chats;

  @override
  void initState() {
    super.initState();
    _chats = _service.watchMyChats();
  }

  void _retry() {
    setState(() => _chats = _service.watchMyChats());
  }

  Future<void> _open(ChatConversation conversation) async {
    try {
      final verified = await _service.openChat(
        jobId: conversation.jobId,
        freelancerUid: conversation.freelancerUid,
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(conversation: verified),
        ),
      );
    } catch (error) {
      // ignore: avoid_print
      print(
        '[chat] openChat failed: '
        '${ChatService.describeErrorForDebug(error)}',
      );
      if (!mounted) return;
      final message = error is ChatServiceException
          ? error.message
          : error is FirebaseException
              ? 'Chat could not be opened (${error.code}).'
              : 'This conversation could not be opened. Check your connection.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        backgroundColor: AppTheme.navy,
        foregroundColor: Colors.white,
        title: const Text(
          'Chats',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
    body: StreamBuilder<List<ChatConversation>>(
      stream: _chats,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return EmptyStateView(
            icon: Icons.cloud_off_rounded,
            title: 'Chats could not be loaded',
            body: 'Check your connection and try again.',
            action: TextButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          );
        }
        final conversations = snapshot.data ?? const <ChatConversation>[];
        if (conversations.isEmpty) {
          return const EmptyStateView(
            icon: Icons.forum_outlined,
            title: 'No chats yet',
            body: 'Chats for accepted proposals will appear here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: conversations.length,
          separatorBuilder: (_, _) => const SizedBox(height: 9),
          itemBuilder: (context, index) {
            final conversation = conversations[index];
            return Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: () => _open(conversation),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.paleTeal,
                  child: Icon(Icons.forum_rounded, color: AppTheme.teal),
                ),
                title: Text(
                  conversation.jobTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  conversation.lastMessage.isEmpty
                      ? 'Accepted proposal conversation'
                      : conversation.lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: SizedBox(
                  width: 56,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (conversation.lastMessageAt != null)
                        Text(
                          _timeLabel(conversation.lastMessageAt!),
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 4),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppTheme.muted,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

String _timeLabel(DateTime value) {
  final now = DateTime.now();
  final diff = now.difference(value);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes}m ago';
  if (diff.inDays < 1) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  return '$day/$month/${value.year}';
}
