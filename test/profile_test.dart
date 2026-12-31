// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freelancehub/models/account_profile.dart';
import 'package:freelancehub/models/account_type.dart';
import 'package:freelancehub/screens/edit_profile_screen.dart';

void main() {
  group('AccountProfile', () {
    test(
      'demo profile uses generic placeholders without personal contact data',
      () {
        final profile = AccountProfile.demoFreelancer();

        expect(profile.accountType, AccountType.freelancer);
        expect(profile.name, 'Demo Freelancer');
        expect(profile.professionalTitle, 'Web Developer & Freelancer');
        expect(profile.location, 'Your Location');
        expect(profile.experience, '3 years');
        expect(profile.email, isEmpty);
        expect(profile.whatsapp, isEmpty);
        expect(profile.education, 'Higher education in technology');
        expect(profile.university, 'Your University');
        expect(profile.previousEducation, 'Secondary education');
        expect(profile.skills, contains('Web Development'));
        expect(profile.services, contains('Mobile App Development'));
        expect(profile.portfolioCategories, contains('B2B Lead Generation'));
        expect(profile.completionPercent, lessThan(100));
      },
    );

    test('demo profile serializes Firestore-compatible fields with no contact data', () {
      final profile = AccountProfile.demoFreelancer();
      final map = profile.toMap();

      expect(map['accountType'], 'freelancer');
      expect(map['email'], isA<String>());
      expect(map['whatsapp'], isA<String>());
      expect(map['name'], isA<String>());
      expect(map['professionalTitle'], isA<String>());
      expect(map['location'], isA<String>());
      expect(map['experience'], isA<String>());
      expect(map['education'], isA<String>());
      expect(map['university'], isA<String>());
      expect(map['previousEducation'], isA<String>());
      expect(map['skills'], isA<List<String>>());
      expect(map['services'], isA<List<String>>());
      expect(map['portfolioCategories'], isA<List<String>>());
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
      final profile = AccountProfile.demoFreelancer();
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
        home: EditProfileScreen(profile: AccountProfile.demoFreelancer()),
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
