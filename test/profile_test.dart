// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freelancehub/models/account_profile.dart';
import 'package:freelancehub/models/account_type.dart';
import 'package:freelancehub/screens/edit_profile_screen.dart';

void main() {
  group('AccountProfile', () {
    test('contains the supplied Freelancer portfolio details', () {
      final profile = AccountProfile.qamberFreelancer();

      expect(profile.accountType, AccountType.freelancer);
      expect(profile.name, 'Qamber Abbas');
      expect(profile.professionalTitle, 'Web Developer & Freelancer');
      expect(profile.location, 'Bahawalpur, Punjab, Pakistan');
      expect(profile.experience, '3 years');
      expect(profile.email, 'itsqamber@gmail.com');
      expect(profile.whatsapp, '+92 328 6109896');
      expect(
        profile.education,
        contains('Bachelor of Artificial Intelligence'),
      );
      expect(profile.university, 'The Islamia University of Bahawalpur');
      expect(
        profile.previousEducation,
        'Intermediate, National College of Commerce',
      );
      expect(profile.skills, contains('Web Development'));
      expect(profile.services, contains('Mobile App Development'));
      expect(profile.portfolioCategories, contains('B2B Lead Generation'));
      expect(profile.completionPercent, 100);
    });

    test('client profile remains independent and empty by default', () {
      const profile = AccountProfile(accountType: AccountType.client);

      expect(profile.isEmpty, isTrue);
      expect(profile.completionPercent, 0);
      expect(profile.toMap()['accountType'], 'client');
      expect(profile.toMap()['name'], isEmpty);
      expect(profile.toMap()['skills'], isEmpty);
    });

    test('Firestore map round trips account-specific profile fields', () {
      final profile = AccountProfile.qamberFreelancer();
      final restored = AccountProfile.fromMap(
        profile.toMap(),
        accountType: AccountType.freelancer,
      );

      expect(restored.name, profile.name);
      expect(restored.skills, profile.skills);
      expect(restored.services, profile.services);
      expect(restored.portfolioCategories, profile.portfolioCategories);
      expect(restored.accountType, AccountType.freelancer);
    });
  });

  testWidgets('edit screen presents editable profile fields', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: EditProfileScreen(profile: AccountProfile.qamberFreelancer()),
      ),
    );

    expect(find.text('Edit profile'), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Professional title'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Skills'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Skills'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Services'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Services'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Portfolio categories'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Portfolio categories'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save profile'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Save profile'), findsOneWidget);
  });
}
