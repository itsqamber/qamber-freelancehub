import 'package:material_ui/material_ui.dart';

import '../models/app_notification.dart';
import '../models/chat_conversation.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import 'chat_screen.dart';
import 'job_detail_screen.dart';
import '../models/account_type.dart';
import '../models/job_post.dart';
import '../services/job_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _service = NotificationService();
  late Stream<List<AppNotification>> _notifications;
  bool _hasUnread = false;

  @override
  void initState() {
    super.initState();
    _notifications = _service.watchMyNotifications();
  }

  void _retry() {
    setState(() => _notifications = _service.watchMyNotifications());
  }

  Future<void> _markAllRead() async {
    try {
      await _service.markAllAsRead();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not mark notifications as read.')),
      );
    }
  }

  Future<void> _onTap(AppNotification notification) async {
    if (!notification.isRead) {
      await _service.markAsRead(notification.id);
    }
    if (!mounted) return;
    switch (notification.type) {
      case NotificationType.proposalReceived:
        await _openJob(notification.referenceId, AccountType.client);
      case NotificationType.proposalAccepted:
      case NotificationType.proposalRejected:
        await _openJob(notification.referenceId, AccountType.freelancer);
      case NotificationType.messageReceived:
        await _openChat(notification.referenceId);
    }
  }

  Future<void> _openJob(String jobId, AccountType accountType) async {
    JobPost job;
    try {
      job = await JobService().loadJob(jobId);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This job could not be loaded.')),
      );
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => JobDetailScreen(job: job, accountType: accountType),
      ),
    );
  }

  Future<void> _openChat(String chatId) async {
    final parts = chatId.split('~');
    if (parts.length != 2) return;
    final jobId = parts[0];
    final freelancerUid = parts[1];
    ChatConversation conversation;
    try {
      conversation = await ChatService().openChat(
        jobId: jobId,
        freelancerUid: freelancerUid,
      );
    } catch (error) {
      // ignore: avoid_print
      print(
        '[chat] openChat failed: '
        '${ChatService.describeErrorForDebug(error)}',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This conversation could not be opened.')),
      );
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(conversation: conversation),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppTheme.navy, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.paleBlue,
              shape: const CircleBorder(),
            ),
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: 'Back',
          ),
        ),
        leadingWidth: 56,
        title: const Text('Notifications'),
        actions: [
          if (_hasUnread)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: StreamBuilder<List<AppNotification>>(
        stream: _notifications,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            // ignore: avoid_print
            print(
              '[notifications] stream error: '
              '${ChatService.describeErrorForDebug(snapshot.error ?? 'unknown error')}',
            );
            return EmptyStateView(
              icon: Icons.cloud_off_rounded,
              title: 'Notifications could not be loaded',
              body: 'Check your connection and try again.',
              action: TextButton.icon(
                onPressed: _retry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            );
          }
          final items = snapshot.data ?? const <AppNotification>[];
          if (items.isEmpty) {
            // Clear the unread flag if it was set before.
            if (_hasUnread) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _hasUnread = false);
              });
            }
            return const EmptyStateView(
              icon: Icons.notifications_none_rounded,
              title: 'No notifications yet',
              body: 'Activity on your jobs and chats will appear here.',
            );
          }
          final hasUnread = items.any((n) => !n.isRead);
          if (hasUnread != _hasUnread) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _hasUnread = hasUnread);
            });
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) =>
                _NotificationTile(item: items[index], onTap: _onTap),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final Future<void> Function(AppNotification) onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: item.isRead ? null : AppTheme.paleBlue,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => onTap(item),
        leading: CircleAvatar(
          backgroundColor: item.isRead
              ? AppTheme.border
              : AppTheme.blue.withValues(alpha: 0.12),
          child: Icon(_iconFor(item.type), color: AppTheme.blue, size: 20),
        ),
        title: Text(
          item.title,
          style: TextStyle(
            color: AppTheme.navy,
            fontWeight: item.isRead ? FontWeight.w500 : FontWeight.w700,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(item.body, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (item.createdAt != null) ...[
              const SizedBox(height: 3),
              Text(
                _timeLabel(item.createdAt!),
                style: const TextStyle(color: AppTheme.muted, fontSize: 11),
              ),
            ],
          ],
        ),
        trailing: item.isRead
            ? null
            : Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: AppTheme.blue,
                  shape: BoxShape.circle,
                ),
              ),
        isThreeLine: true,
      ),
    );
  }
}

IconData _iconFor(NotificationType type) => switch (type) {
  NotificationType.proposalReceived => Icons.inbox_rounded,
  NotificationType.proposalAccepted => Icons.check_circle_outline_rounded,
  NotificationType.proposalRejected => Icons.cancel_outlined,
  NotificationType.messageReceived => Icons.chat_bubble_outline_rounded,
};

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
