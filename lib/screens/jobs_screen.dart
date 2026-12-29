// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/account_type.dart';
import '../models/job_post.dart';
import '../services/job_service.dart';
import '../theme/app_theme.dart';
import 'job_detail_screen.dart';
import 'job_editor_screen.dart';

class JobsScreen extends StatefulWidget {
  const JobsScreen({required this.accountType, super.key});

  final AccountType accountType;

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  final _jobs = JobService();
  final _searchController = TextEditingController();
  final _minimumController = TextEditingController();
  final _maximumController = TextEditingController();
  late Future<List<JobPost>> _loadingJobs;
  String _category = 'All categories';

  bool get _isClient => widget.accountType == AccountType.client;

  @override
  void initState() {
    super.initState();
    _loadingJobs = _loadJobs();
  }

  Future<List<JobPost>> _loadJobs() =>
      _isClient ? _jobs.loadMyJobs() : _jobs.loadOpenJobs();

  Future<void> _refresh() async {
    if (!mounted) return;
    final pendingJobs = _loadJobs();
    setState(() {
      _loadingJobs = pendingJobs;
    });
    try {
      await pendingJobs;
    } catch (_) {
      // FutureBuilder presents the load error and its retry action.
    }
  }

  Future<void> _createJob() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const JobEditorScreen()),
    );
    if (!mounted || changed != true) return;
    await _refresh();
  }

  Future<void> _openJob(JobPost job) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            JobDetailScreen(job: job, accountType: widget.accountType),
      ),
    );
    if (!mounted || changed != true) return;
    await _refresh();
  }

  List<JobPost> _filterJobs(
    List<JobPost> jobs, {
    required String selectedCategory,
  }) {
    final query = _searchController.text.trim().toLowerCase();
    final minimum = double.tryParse(_minimumController.text.trim());
    final maximum = double.tryParse(_maximumController.text.trim());
    return jobs
        .where((job) {
          final matchesText =
              query.isEmpty ||
              job.title.toLowerCase().contains(query) ||
              job.description.toLowerCase().contains(query) ||
              job.requiredSkills.any(
                (skill) => skill.toLowerCase().contains(query),
              );
          final matchesCategory =
              selectedCategory == 'All categories' ||
              job.category == selectedCategory;
          final matchesMinimum = minimum == null || job.budget >= minimum;
          final matchesMaximum = maximum == null || job.budget <= maximum;
          return matchesText &&
              matchesCategory &&
              matchesMinimum &&
              matchesMaximum;
        })
        .toList(growable: false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minimumController.dispose();
    _maximumController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isClient ? 'My job posts' : 'Find work')),
      floatingActionButton: _isClient
          ? FloatingActionButton.extended(
              onPressed: _createJob,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Post a job'),
            )
          : null,
      body: SafeArea(
        child: FutureBuilder<List<JobPost>>(
          future: _loadingJobs,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _message(
                icon: Icons.cloud_off_rounded,
                title: 'Jobs could not be loaded',
                body: 'Check your connection and try again.',
                action: FilledButton.icon(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try again'),
                ),
              );
            }
            final allJobs = snapshot.data ?? const <JobPost>[];
            if (allJobs.isEmpty) {
              return _message(
                icon: _isClient ? Icons.post_add_rounded : Icons.work_outline,
                title: _isClient ? 'No jobs posted yet' : 'No open jobs yet',
                body: _isClient
                    ? 'Create a job post to start receiving proposals.'
                    : 'Open job posts will appear here when clients publish them.',
                action: _isClient
                    ? FilledButton.icon(
                        onPressed: _createJob,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Create your first job'),
                      )
                    : null,
              );
            }
            final categories =
                allJobs.map((job) => job.category).toSet().toList()..sort();
            final selectedCategory = categories.contains(_category)
                ? _category
                : 'All categories';
            final filteredJobs = _filterJobs(
              allJobs,
              selectedCategory: selectedCategory,
            );
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 96),
                children: [
                  if (!_isClient) ...[
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search_rounded),
                        labelText: 'Search jobs or skills',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: ['All categories', ...categories].map((value) {
                        return DropdownMenuItem(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (value) =>
                          setState(() => _category = value ?? 'All categories'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _minimumController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Minimum budget',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _maximumController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Maximum budget',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ] else ...[
                    const Text(
                      'Your posts and their current status',
                      style: TextStyle(color: AppTheme.muted),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (filteredJobs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: Center(
                        child: Text(
                          'No jobs match those filters.',
                          style: TextStyle(color: AppTheme.muted),
                        ),
                      ),
                    )
                  else
                    ...filteredJobs.map(
                      (job) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _JobCard(job: job, onTap: () => _openJob(job)),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _message({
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
          Icon(icon, color: AppTheme.blue, size: 48),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.navy,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 18), action],
        ],
      ),
    ),
  );
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.job, required this.onTap});

  final JobPost job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      job.title,
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _StatusPill(label: job.status.name),
                ],
              ),
              const SizedBox(height: 7),
              Text(job.category, style: const TextStyle(color: AppTheme.muted)),
              const SizedBox(height: 10),
              Text(
                job.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(height: 1.4),
              ),
              const SizedBox(height: 13),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _InfoChip(
                    icon: Icons.payments_outlined,
                    label: job.budgetLabel,
                  ),
                  _InfoChip(
                    icon: Icons.event_outlined,
                    label: 'Due ${_dateLabel(job.deadline)}',
                  ),
                ],
              ),
              if (job.requiredSkills.isNotEmpty) ...[
                const SizedBox(height: 11),
                Text(
                  job.requiredSkills.take(5).join(' · '),
                  style: const TextStyle(color: AppTheme.blue, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 16, color: AppTheme.blue),
    label: Text(label, style: const TextStyle(fontSize: 12)),
    visualDensity: VisualDensity.compact,
    side: BorderSide.none,
    backgroundColor: AppTheme.paleBlue,
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: label == 'open'
          ? const Color(0xFFE8F7EF)
          : const Color(0xFFF0F1F4),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label.toUpperCase(),
      style: TextStyle(
        color: label == 'open' ? const Color(0xFF258052) : AppTheme.muted,
        fontSize: 10,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

String _dateLabel(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
