import 'package:cloud_firestore/cloud_firestore.dart';

enum JobBudgetType { fixed, hourly }

enum JobStatus { open, closed }

class JobDraft {
  const JobDraft({
    required this.title,
    required this.description,
    required this.category,
    required this.budget,
    required this.budgetType,
    required this.deadline,
    required this.requiredSkills,
  });

  final String title;
  final String description;
  final String category;
  final double budget;
  final JobBudgetType budgetType;
  final DateTime deadline;
  final List<String> requiredSkills;

  String? validate() {
    if (title.trim().isEmpty) {
      return 'Enter a job title.';
    }
    if (title.trim().length > 100) {
      return 'Job titles can be at most 100 characters.';
    }
    if (description.trim().isEmpty) {
      return 'Enter a job description.';
    }
    if (description.trim().length > 10000) {
      return 'Descriptions can be at most 10,000 characters.';
    }
    if (category.trim().isEmpty) {
      return 'Choose a category.';
    }
    if (!budget.isFinite || budget <= 0 || budget > 1000000000) {
      return 'Enter a valid budget greater than zero.';
    }
    if (!deadline.isAfter(DateTime.now())) {
      return 'Choose a deadline in the future.';
    }
    final skills = requiredSkills
        .map((skill) => skill.trim())
        .where((skill) => skill.isNotEmpty);
    if (skills.length > 20) {
      return 'Add no more than 20 required skills.';
    }
    return null;
  }

  Map<String, Object?> toFirestore({required String clientId}) => {
    'clientId': clientId,
    'title': title.trim(),
    'description': description.trim(),
    'category': category.trim(),
    'budget': budget,
    'budgetType': budgetType.name,
    'deadline': Timestamp.fromDate(deadline),
    'requiredSkills': requiredSkills
        .map((skill) => skill.trim())
        .where((skill) => skill.isNotEmpty)
        .toList(growable: false),
  };
}

class JobPost {
  const JobPost({
    required this.id,
    required this.clientId,
    required this.title,
    required this.description,
    required this.category,
    required this.budget,
    required this.budgetType,
    required this.deadline,
    required this.requiredSkills,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String clientId;
  final String title;
  final String description;
  final String category;
  final double budget;
  final JobBudgetType budgetType;
  final DateTime deadline;
  final List<String> requiredSkills;
  final JobStatus status;
  final DateTime createdAt;

  factory JobPost.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;
    return JobPost(
      id: document.id,
      clientId: data['clientId'] as String,
      title: data['title'] as String,
      description: data['description'] as String,
      category: data['category'] as String,
      budget: (data['budget'] as num).toDouble(),
      budgetType: JobBudgetType.values.byName(data['budgetType'] as String),
      deadline: (data['deadline'] as Timestamp).toDate(),
      requiredSkills: (data['requiredSkills'] as List).cast<String>(),
      status: JobStatus.values.byName(data['status'] as String),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  String get budgetLabel =>
      '${budget.toStringAsFixed(budget % 1 == 0 ? 0 : 2)} / ${budgetType.name}';
}
