import '../models/account_type.dart';

class AccountProfile {
  const AccountProfile({
    required this.accountType,
    this.name = '',
    this.professionalTitle = '',
    this.location = '',
    this.experience = '',
    this.email = '',
    this.whatsapp = '',
    this.education = '',
    this.university = '',
    this.previousEducation = '',
    this.skills = const [],
    this.services = const [],
    this.portfolioCategories = const [],
  });

  final AccountType accountType;
  final String name;
  final String professionalTitle;
  final String location;
  final String experience;
  final String email;
  final String whatsapp;
  final String education;
  final String university;
  final String previousEducation;
  final List<String> skills;
  final List<String> services;
  final List<String> portfolioCategories;

  static const int completionFieldCount = 12;

  int get completedFieldCount => [
    name,
    professionalTitle,
    location,
    experience,
    email,
    whatsapp,
    education,
    university,
    previousEducation,
    skills.join(),
    services.join(),
    portfolioCategories.join(),
  ].where((value) => value.trim().isNotEmpty).length;

  int get completionPercent =>
      (completedFieldCount * 100 / completionFieldCount).round();

  bool get isEmpty => completedFieldCount == 0;

  factory AccountProfile.qamberFreelancer() => const AccountProfile(
    accountType: AccountType.freelancer,
    name: 'Qamber Abbas',
    professionalTitle: 'Web Developer & Freelancer',
    location: 'Bahawalpur, Punjab, Pakistan',
    experience: '3 years',
    email: 'itsqamber@gmail.com',
    whatsapp: '+92 328 6109896',
    education: 'Bachelor of Artificial Intelligence (currently pursuing)',
    university: 'The Islamia University of Bahawalpur',
    previousEducation: 'Intermediate, National College of Commerce',
    skills: [
      'Web Development',
      'App Development',
      'Data Entry',
      'Virtual Assistance',
      'Microsoft Office',
      'B2B Lead Generation',
      'Freelancing',
      'Web Research & Data Collection',
    ],
    services: [
      'Professional Website Development',
      'Mobile App Development',
      'Data Entry & Data Management',
      'Virtual Assistant Services',
      'Microsoft Office Services',
      'B2B Lead Generation',
      'Web Research & Data Collection',
    ],
    portfolioCategories: [
      'Website Development',
      'Data Entry & Management',
      'B2B Lead Generation',
    ],
  );

  factory AccountProfile.fromMap(
    Map<String, dynamic> data, {
    required AccountType accountType,
  }) {
    List<String> readList(String key) {
      final value = data[key];
      if (value is! List) return const [];
      return value.whereType<String>().toList(growable: false);
    }

    String readString(String key) =>
        data[key] is String ? data[key] as String : '';

    return AccountProfile(
      accountType: accountType,
      name: readString('name'),
      professionalTitle: readString('professionalTitle'),
      location: readString('location'),
      experience: readString('experience'),
      email: readString('email'),
      whatsapp: readString('whatsapp'),
      education: readString('education'),
      university: readString('university'),
      previousEducation: readString('previousEducation'),
      skills: readList('skills'),
      services: readList('services'),
      portfolioCategories: readList('portfolioCategories'),
    );
  }

  Map<String, Object?> toMap() => {
    'accountType': accountType.name,
    'name': name.trim(),
    'professionalTitle': professionalTitle.trim(),
    'location': location.trim(),
    'experience': experience.trim(),
    'email': email.trim(),
    'whatsapp': whatsapp.trim(),
    'education': education.trim(),
    'university': university.trim(),
    'previousEducation': previousEducation.trim(),
    'skills': skills
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList(),
    'services': services
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList(),
    'portfolioCategories': portfolioCategories
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList(),
  };

  AccountProfile copyWith({
    String? name,
    String? professionalTitle,
    String? location,
    String? experience,
    String? email,
    String? whatsapp,
    String? education,
    String? university,
    String? previousEducation,
    List<String>? skills,
    List<String>? services,
    List<String>? portfolioCategories,
  }) => AccountProfile(
    accountType: accountType,
    name: name ?? this.name,
    professionalTitle: professionalTitle ?? this.professionalTitle,
    location: location ?? this.location,
    experience: experience ?? this.experience,
    email: email ?? this.email,
    whatsapp: whatsapp ?? this.whatsapp,
    education: education ?? this.education,
    university: university ?? this.university,
    previousEducation: previousEducation ?? this.previousEducation,
    skills: skills ?? this.skills,
    services: services ?? this.services,
    portfolioCategories: portfolioCategories ?? this.portfolioCategories,
  );
}
