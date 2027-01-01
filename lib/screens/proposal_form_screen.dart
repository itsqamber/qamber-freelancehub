// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/job_post.dart';
import '../services/job_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_components.dart';

class ProposalFormScreen extends StatefulWidget {
  const ProposalFormScreen({required this.job, super.key});

  final JobPost job;

  @override
  State<ProposalFormScreen> createState() => _ProposalFormScreenState();
}

class _ProposalFormScreenState extends State<ProposalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = JobService();
  final _coverLetter = TextEditingController();
  final _price = TextEditingController();
  final _deliveryDays = TextEditingController();
  var _submitting = false;
  String? _error;

  @override
  void dispose() {
    _coverLetter.dispose();
    _price.dispose();
    _deliveryDays.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _service.submitProposal(
        jobId: widget.job.id,
        coverLetter: _coverLetter.text,
        proposedPrice: double.parse(_price.text.trim()),
        deliveryDays: int.parse(_deliveryDays.text.trim()),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is JobServiceException ? error.message : 'Your proposal could not be submitted. Check your connection and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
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
          'Submit proposal',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.navy, AppTheme.blue],
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.job.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${widget.job.category} • Client budget: ${widget.job.budgetLabel}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _coverLetter,
                minLines: 6,
                maxLines: 10,
                maxLength: 5000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Cover letter',
                  hintText: 'Explain how you would approach this work.',
                  alignLabelWithHint: true,
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Write a cover letter.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Your proposed price',
                  helperText:
                      'Proposal is submitted as ${widget.job.budgetType.name}.',
                ),
                validator: (value) {
                  final price = double.tryParse(value?.trim() ?? '');
                  if (price == null || !price.isFinite || price <= 0) {
                    return 'Enter a valid proposed price.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deliveryDays,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Estimated delivery time',
                  suffixText: 'days',
                ),
                validator: (value) {
                  final days = int.tryParse(value?.trim() ?? '');
                  if (days == null || days < 1 || days > 3650) {
                    return 'Enter delivery time from 1 to 3,650 days.';
                  }
                  return null;
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                AuthNotice(message: _error!),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(_submitting ? 'Submitting...' : 'Send proposal'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
