// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/account_type.dart';
import '../models/job_post.dart';
import '../models/job_proposal.dart';
import '../services/chat_service.dart';
import '../services/job_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import 'chat_screen.dart';
import 'job_editor_screen.dart';
import 'job_proposals_screen.dart';
import 'proposal_form_screen.dart';

class JobDetailScreen extends StatefulWidget {
  const JobDetailScreen({
    required this.job,
    required this.accountType,
    super.key,
  });

  final JobPost job;
  final AccountType accountType;

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  final _service = JobService();
  final _chats = ChatService();
  late JobPost _job;
  late Future<JobProposal?> _proposal;
  var _closing = false;

  bool get _isClient => widget.accountType == AccountType.client;

  @override
  void initState() {
    super.initState();
    _job = widget.job;
    _proposal = widget.accountType == AccountType.freelancer
        ? _service.loadMyProposal(_job.id)
        : Future.value(null);
  }

  Future<void> _edit() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => JobEditorScreen(job: _job)),
    );
    if (!mounted || changed != true) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _closeJob() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Close this job?'),
        content: const Text(
          'Freelancers will no longer be able to submit proposals. Existing proposals remain available to you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep open'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Close job'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _closing = true);
    try {
      await _service.closeJob(_job.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The job could not be closed. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _closing = false);
    }
  }

  Future<void> _submitProposal() async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => ProposalFormScreen(job: _job)),
    );
    if (!mounted || submitted != true) return;
    final pendingProposal = _service.loadMyProposal(_job.id);
    setState(() {
      _proposal = pendingProposal;
    });
  }

  Future<void> _openChat(JobProposal proposal) async {
    try {
      final conversation = await _chats.openChat(
        jobId: _job.id,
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
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        backgroundColor: AppTheme.navy,
        foregroundColor: Colors.white,
        title: const Text(
          'Job details',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    _job.title,
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _StatusBadge(status: _job.status),
              ],
            ),
            const SizedBox(height: 7),
            Text(_job.category, style: const TextStyle(color: AppTheme.blue)),
            const SizedBox(height: 18),
            Wrap(
              spacing: 9,
              runSpacing: 8,
              children: [
                _Metric(icon: Icons.payments_outlined, value: _job.budgetLabel),
                _Metric(
                  icon: Icons.event_outlined,
                  value: 'Due ${_dateLabel(_job.deadline)}',
                ),
              ],
            ),
            const SizedBox(height: 24),
            _section('About this job', _job.description),
            const SizedBox(height: 20),
            const Text(
              'Required skills',
              style: TextStyle(
                color: AppTheme.navy,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            if (_job.requiredSkills.isEmpty)
              const Text(
                'No specific skills listed.',
                style: TextStyle(color: AppTheme.muted),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _job.requiredSkills
                    .map((skill) => Chip(label: Text(skill)))
                    .toList(),
              ),
            const SizedBox(height: 24),
            if (_isClient) ...[
              if (_job.status == JobStatus.open) ...[
                FilledButton.icon(
                  onPressed: _edit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit job'),
                ),
                const SizedBox(height: 9),
                OutlinedButton.icon(
                  onPressed: _closing ? null : _closeJob,
                  icon: _closing
                      ? const SizedBox.square(
                          dimension: 17,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.lock_outline_rounded),
                  label: Text(_closing ? 'Closing...' : 'Close job'),
                ),
              ],
              const SizedBox(height: 9),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => JobProposalsScreen(job: _job),
                  ),
                ),
                icon: const Icon(Icons.inbox_outlined),
                label: const Text('View proposals'),
              ),
            ] else ...[
              FutureBuilder<JobProposal?>(
                future: _proposal,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return EmptyStateView(
                      icon: Icons.cloud_off_rounded,
                      title: 'Proposal status unavailable',
                      body: 'Refresh and try again.',
                    );
                  }
                  final proposal = snapshot.data;
                  if (proposal != null) {
                    final statusColor = switch (proposal.status) {
                      ProposalStatus.accepted => const Color(0xFF258052),
                      ProposalStatus.rejected => const Color(0xFFB42336),
                      ProposalStatus.pending => AppTheme.blue,
                    };
                    final statusBg = switch (proposal.status) {
                      ProposalStatus.accepted => const Color(0xFFE8F7EF),
                      ProposalStatus.rejected => const Color(0xFFFFEFF0),
                      ProposalStatus.pending => AppTheme.paleBlue,
                    };
                    final statusIcon = switch (proposal.status) {
                      ProposalStatus.accepted =>
                        Icons.check_circle_outline_rounded,
                      ProposalStatus.rejected => Icons.cancel_outlined,
                      ProposalStatus.pending => Icons.hourglass_top_rounded,
                    };
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            children: [
                              Icon(statusIcon, color: statusColor, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Your proposal: ${proposal.status.name}.',
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (proposal.status == ProposalStatus.accepted) ...[
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: () => _openChat(proposal),
                            icon: const Icon(Icons.chat_bubble_outline_rounded),
                            label: const Text('Open chat'),
                          ),
                        ],
                      ],
                    );
                  }
                  if (_job.status != JobStatus.open) {
                    return const Text(
                      'This job is closed and is no longer accepting proposals.',
                      style: TextStyle(color: AppTheme.muted),
                    );
                  }
                  return SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _submitProposal,
                      icon: const Icon(Icons.send_rounded),
                      label: const Text('Submit a proposal'),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _section(String title, String content) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: AppTheme.navy,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 8),
      Text(content, style: const TextStyle(height: 1.5)),
    ],
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 16, color: AppTheme.blue),
    label: Text(value),
    side: BorderSide.none,
    backgroundColor: AppTheme.paleBlue,
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final JobStatus status;

  @override
  Widget build(BuildContext context) => Chip(
    label: Text(status.name.toUpperCase()),
    backgroundColor: status == JobStatus.open
        ? const Color(0xFFE8F7EF)
        : const Color(0xFFF0F1F4),
    side: BorderSide.none,
  );
}

String _dateLabel(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
