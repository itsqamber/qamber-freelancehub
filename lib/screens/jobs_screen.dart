// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/account_type.dart';
import '../models/job_post.dart';
import '../services/job_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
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

  bool get _hasActiveFilters =>
      _searchController.text.trim().isNotEmpty ||
      _minimumController.text.trim().isNotEmpty ||
      _maximumController.text.trim().isNotEmpty ||
      _category != 'All categories';

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _minimumController.clear();
      _maximumController.clear();
      _category = 'All categories';
    });
  }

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
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        backgroundColor: AppTheme.navy,
        foregroundColor: Colors.white,
        title: Text(
          _isClient ? 'My job posts' : 'Find work',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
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
              return EmptyStateView(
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
              return EmptyStateView(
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
                  const _JobsHeader(),
                  const SizedBox(height: 14),
                  if (!_isClient) ...[
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        labelText: 'Search jobs or skills',
                        suffixIcon: _hasActiveFilters
                            ? IconButton(
                                tooltip: 'Clear filters',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: _clearFilters,
                              )
                            : null,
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
                    EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No matching jobs',
                      body: 'Try adjusting your filters.',
                      action: TextButton.icon(
                        onPressed: _clearFilters,
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Clear filters'),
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
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: job.requiredSkills
                      .take(5)
                      .map(
                        (skill) => Chip(
                          label: Text(
                            skill,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.navy,
                            ),
                          ),
                          backgroundColor: AppTheme.paleBlue,
                          side: BorderSide.none,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          padding: EdgeInsets.zero,
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _JobsHeader extends StatelessWidget {
  const _JobsHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.navy, AppTheme.blue],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Find the right work',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Browse open jobs or manage your posts',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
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
