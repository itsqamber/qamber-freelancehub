// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/job_post.dart';
import '../services/job_service.dart';
import '../theme/app_theme.dart';

class JobEditorScreen extends StatefulWidget {
  const JobEditorScreen({this.job, super.key});

  final JobPost? job;

  @override
  State<JobEditorScreen> createState() => _JobEditorScreenState();
}

class _JobEditorScreenState extends State<JobEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = JobService();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _category;
  late final TextEditingController _budget;
  late final TextEditingController _skills;
  late DateTime _deadline;
  var _budgetType = JobBudgetType.fixed;
  var _saving = false;
  String? _error;

  bool get _editing => widget.job != null;

  @override
  void initState() {
    super.initState();
    final job = widget.job;
    _title = TextEditingController(text: job?.title ?? '');
    _description = TextEditingController(text: job?.description ?? '');
    _category = TextEditingController(text: job?.category ?? '');
    _budget = TextEditingController(text: job?.budget.toString() ?? '');
    _skills = TextEditingController(text: job?.requiredSkills.join(', ') ?? '');
    _deadline = job?.deadline ?? DateTime.now().add(const Duration(days: 7));
    _budgetType = job?.budgetType ?? JobBudgetType.fixed;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _category.dispose();
    _budget.dispose();
    _skills.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? 'Enter $label.' : null;

  Future<void> _chooseDeadline() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: _deadline.isBefore(today) ? today : _deadline,
      firstDate: today,
      lastDate: today.add(const Duration(days: 3650)),
    );
    if (selected != null) {
      setState(() {
        _deadline = DateTime(
          selected.year,
          selected.month,
          selected.day,
          23,
          59,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final draft = JobDraft(
      title: _title.text,
      description: _description.text,
      category: _category.text,
      budget: double.parse(_budget.text.trim()),
      budgetType: _budgetType,
      deadline: _deadline,
      requiredSkills: _skills.text
          .split(',')
          .map((skill) => skill.trim())
          .where((skill) => skill.isNotEmpty)
          .toList(),
    );
    final validationMessage = draft.validate();
    if (validationMessage != null) {
      setState(() => _error = validationMessage);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_editing) {
        await _service.updateJob(widget.job!.id, draft);
      } else {
        await _service.createJob(draft);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is JobServiceException ? error.message : 'The job could not be saved. Check your connection and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit job' : 'Post a job')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              const Text(
                'Describe the work clearly',
                style: TextStyle(
                  color: AppTheme.navy,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Clear scope, budget, and timing help freelancers send relevant proposals.',
                style: TextStyle(color: AppTheme.muted, height: 1.4),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _title,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Job title'),
                validator: (value) => _required(value, 'a title'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                minLines: 5,
                maxLines: 9,
                maxLength: 10000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                ),
                validator: (value) => _required(value, 'a description'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _category,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  hintText: 'For example: Web Development',
                ),
                validator: (value) => _required(value, 'a category'),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _budget,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Budget amount',
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || !parsed.isFinite || parsed <= 0) {
                          return 'Enter a valid budget.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<JobBudgetType>(
                      initialValue: _budgetType,
                      decoration: const InputDecoration(
                        labelText: 'Budget type',
                      ),
                      items: JobBudgetType.values.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Text(
                            type == JobBudgetType.fixed ? 'Fixed' : 'Hourly',
                          ),
                        );
                      }).toList(),
                      onChanged: (value) => setState(
                        () => _budgetType = value ?? JobBudgetType.fixed,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _chooseDeadline,
                icon: const Icon(Icons.calendar_month_rounded),
                label: Text('Deadline: ${_dateLabel(_deadline)}'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _skills,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Required skills',
                  hintText: 'Flutter, Firebase, UI design',
                  helperText: 'Separate skills with commas (up to 20).',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, height: 1.35),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.publish_rounded),
                  label: Text(
                    _saving
                        ? 'Saving...'
                        : _editing
                        ? 'Save changes'
                        : 'Publish job',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _dateLabel(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
