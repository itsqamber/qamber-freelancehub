// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/job_post.dart';
import '../models/job_proposal.dart';
import '../services/chat_service.dart';
import '../services/job_service.dart';
import '../theme/app_theme.dart';
import 'chat_screen.dart';

class JobProposalsScreen extends StatefulWidget {
  const JobProposalsScreen({required this.job, super.key});

  final JobPost job;

  @override
  State<JobProposalsScreen> createState() => _JobProposalsScreenState();
}

class _JobProposalsScreenState extends State<JobProposalsScreen> {
  final _service = JobService();
  final _chats = ChatService();
  late Future<List<JobProposal>> _proposals;
  String? _updatingId;

  @override
  void initState() {
    super.initState();
    _proposals = _service.loadProposalsForJob(widget.job.id);
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final pendingProposals = _service.loadProposalsForJob(widget.job.id);
    setState(() {
      _proposals = pendingProposals;
    });
    try {
      await pendingProposals;
    } catch (_) {
      // FutureBuilder presents the load error and its retry action.
    }
  }

  Future<void> _setStatus(JobProposal proposal, ProposalStatus status) async {
    setState(() => _updatingId = proposal.freelancerId);
    try {
      await _service.setProposalStatus(
        jobId: widget.job.id,
        freelancerId: proposal.freelancerId,
        status: status,
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Proposal ${status.name}.')));
        final pendingProposals = _service.loadProposalsForJob(widget.job.id);
        setState(() {
          _proposals = pendingProposals;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Proposal status could not be changed. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingId = null);
    }
  }

  Future<void> _openChat(JobProposal proposal) async {
    try {
      final conversation = await _chats.openChat(
        jobId: widget.job.id,
        freelancerUid: proposal.freelancerId,
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(conversation: conversation),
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Proposals')),
      body: FutureBuilder<List<JobProposal>>(
        future: _proposals,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _emptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Proposals could not be loaded',
              body: 'Check your connection and try again.',
              action: TextButton.icon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            );
          }
          final proposals = snapshot.data ?? const <JobProposal>[];
          if (proposals.isEmpty) {
            return _emptyState(
              icon: Icons.inbox_outlined,
              title: 'No proposals yet',
              body: 'New freelancer proposals for this job will appear here.',
            );
          }
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: proposals.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ProposalCard(
                  proposal: proposals[index],
                  isUpdating: _updatingId == proposals[index].freelancerId,
                  onAccept: () =>
                      _setStatus(proposals[index], ProposalStatus.accepted),
                  onReject: () =>
                      _setStatus(proposals[index], ProposalStatus.rejected),
                  onChat: () => _openChat(proposals[index]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _emptyState({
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
          Icon(icon, color: AppTheme.blue, size: 45),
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
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 10), action],
        ],
      ),
    ),
  );
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard({
    required this.proposal,
    required this.isUpdating,
    required this.onAccept,
    required this.onReject,
    required this.onChat,
  });

  final JobProposal proposal;
  final bool isUpdating;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final pending = proposal.status == ProposalStatus.pending;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Freelancer proposal',
                    style: TextStyle(
                      color: AppTheme.navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _StatusTag(status: proposal.status),
              ],
            ),
            const SizedBox(height: 12),
            Text(proposal.coverLetter, style: const TextStyle(height: 1.45)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  avatar: const Icon(Icons.payments_outlined, size: 16),
                  label: Text('${proposal.proposedPrice} proposed'),
                ),
                Chip(
                  avatar: const Icon(Icons.schedule_rounded, size: 16),
                  label: Text('${proposal.deliveryDays} days'),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              'Submitted ${_dateLabel(proposal.submittedAt)}',
              style: const TextStyle(color: AppTheme.muted, fontSize: 12),
            ),
            if (pending) ...[
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isUpdating ? null : onReject,
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: isUpdating ? null : onAccept,
                      child: isUpdating
                          ? const SizedBox.square(
                              dimension: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ],
            if (proposal.status == ProposalStatus.accepted) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onChat,
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: const Text('Open chat'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.status});

  final ProposalStatus status;

  @override
  Widget build(BuildContext context) => Chip(
    label: Text(status.name.toUpperCase()),
    visualDensity: VisualDensity.compact,
    backgroundColor: switch (status) {
      ProposalStatus.pending => AppTheme.paleBlue,
      ProposalStatus.accepted => const Color(0xFFE8F7EF),
      ProposalStatus.rejected => const Color(0xFFFFEEEE),
    },
    side: BorderSide.none,
  );
}

String _dateLabel(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
