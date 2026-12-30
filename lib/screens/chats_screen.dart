// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/chat_conversation.dart';
import '../services/chat_service.dart';
import '../theme/app_theme.dart';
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
      if (!mounted) return;
      final message = error is ChatServiceException
          ? error.message
          : 'This conversation could not be opened. Check your connection.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chats')),
    body: StreamBuilder<List<ChatConversation>>(
      stream: _chats,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _state(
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
          return _state(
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
                  backgroundColor: AppTheme.paleBlue,
                  child: Icon(Icons.forum_rounded, color: AppTheme.blue),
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            );
          },
        );
      },
    ),
  );

  Widget _state({
    required IconData icon,
    required String title,
    required String body,
    Widget? action,
  }) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.blue, size: 46),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.navy,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(body, textAlign: TextAlign.center),
          ?action,
        ],
      ),
    ),
  );
}
