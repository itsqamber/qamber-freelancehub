// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/account_profile.dart';
import '../models/account_type.dart';
import '../theme/app_theme.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({required this.profile, super.key});

  final AccountProfile profile;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;

  String get _accountTypeLabel =>
      widget.profile.accountType.label.toLowerCase();

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _controllers = {
      'name': TextEditingController(text: profile.name),
      'professionalTitle': TextEditingController(
        text: profile.professionalTitle,
      ),
      'location': TextEditingController(text: profile.location),
      'experience': TextEditingController(text: profile.experience),
      'email': TextEditingController(text: profile.email),
      'whatsapp': TextEditingController(text: profile.whatsapp),
      'education': TextEditingController(text: profile.education),
      'university': TextEditingController(text: profile.university),
      'previousEducation': TextEditingController(
        text: profile.previousEducation,
      ),
      'skills': TextEditingController(text: profile.skills.join(', ')),
      'services': TextEditingController(text: profile.services.join(', ')),
      'portfolioCategories': TextEditingController(
        text: profile.portfolioCategories.join(', '),
      ),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _text(String key) => _controllers[key]!.text.trim();

  List<String> _list(String key) =>
      _text(key)
          .split(RegExp(r'[,\n]'))
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList(growable: false);

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final profile = widget.profile.copyWith(
      name: _text('name'),
      professionalTitle: _text('professionalTitle'),
      location: _text('location'),
      experience: _text('experience'),
      email: _text('email'),
      whatsapp: _text('whatsapp'),
      education: _text('education'),
      university: _text('university'),
      previousEducation: _text('previousEducation'),
      skills: _list('skills'),
      services: _list('services'),
      portfolioCategories: _list('portfolioCategories'),
    );
    Navigator.of(context).pop(profile);
  }

  Widget _field(
    String key,
    String label, {
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: _controllers[key],
      keyboardType: keyboardType,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: label, hintText: hint),
      validator: validator,
    ),
  );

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
        'Edit profile',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
      ),
    ),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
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
              child: Text(
                'Your $_accountTypeLabel profile',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Update the details you want to show on your profile. Leave fields empty if they do not apply.',
              style: TextStyle(color: AppTheme.muted, height: 1.4),
            ),
            const SizedBox(height: 22),
            _field('name', 'Name'),
            _field('professionalTitle', 'Professional title'),
            _field('location', 'Location'),
            _field('experience', 'Experience', hint: 'For example, 3 years'),
            _field(
              'email',
              'Profile contact email',
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isNotEmpty &&
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            _field('whatsapp', 'WhatsApp'),
            _field('education', 'Education'),
            _field('university', 'University'),
            _field('previousEducation', 'Previous education'),
            _field(
              'skills',
              'Skills',
              hint: 'Separate items with commas or new lines',
              maxLines: 3,
            ),
            _field(
              'services',
              'Services',
              hint: 'Separate items with commas or new lines',
              maxLines: 4,
            ),
            _field(
              'portfolioCategories',
              'Portfolio categories',
              hint: 'Separate items with commas or new lines',
              maxLines: 3,
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save profile'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: AppTheme.blue,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
