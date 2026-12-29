import 'package:flutter_test/flutter_test.dart';
import 'package:freelancehub/models/job_post.dart';

void main() {
  group('JobDraft validation', () {
    JobDraft draft({
      String title = 'Build a portfolio website',
      String description = 'Create a responsive company portfolio.',
      String category = 'Web Development',
      double budget = 800,
      DateTime? deadline,
      List<String> requiredSkills = const ['Flutter', 'Firebase'],
    }) => JobDraft(
      title: title,
      description: description,
      category: category,
      budget: budget,
      budgetType: JobBudgetType.fixed,
      deadline: deadline ?? DateTime.now().add(const Duration(days: 5)),
      requiredSkills: requiredSkills,
    );

    test('accepts a complete job with future deadline', () {
      expect(draft().validate(), isNull);
    });

    test('requires title, description, and category', () {
      expect(draft(title: ' ').validate(), 'Enter a job title.');
      expect(draft(description: '').validate(), 'Enter a job description.');
      expect(draft(category: ' ').validate(), 'Choose a category.');
    });

    test('rejects invalid budgets and past deadlines', () {
      expect(
        draft(budget: 0).validate(),
        'Enter a valid budget greater than zero.',
      );
      expect(
        draft(deadline: DateTime.now().subtract(const Duration(days: 1)))
            .validate(),
        'Choose a deadline in the future.',
      );
    });

    test('serializes ownership and job fields', () {
      final data = draft().toFirestore(clientId: 'client-1');

      expect(data['clientId'], 'client-1');
      expect(data['title'], 'Build a portfolio website');
      expect(data['budgetType'], 'fixed');
      expect(data['requiredSkills'], ['Flutter', 'Firebase']);
      expect(data.containsKey('status'), isFalse);
    });
  });
}
