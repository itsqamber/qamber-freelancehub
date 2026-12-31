import 'package:freelancehub/models/account_type.dart';
import 'package:freelancehub/services/profile_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('owner email configuration', () {
    test(
      'missing OWNER_EMAIL (empty default) disables owner-specific seeding',
      () {
        // The default `flutter test` run supplies no OWNER_EMAIL, so the
        // compile-time value is empty and owner behavior must be disabled.
        expect(ProfileService.ownerEmail, isEmpty);
        expect(
          ProfileService.shouldSeedOwnerProfile(
            accountType: AccountType.freelancer,
            userEmail: 'owner@example.com',
            emailVerified: true,
          ),
          isFalse,
        );
      },
    );

    test('empty configured owner disables matching', () {
      expect(
        ProfileService.shouldSeedOwnerProfile(
          accountType: AccountType.freelancer,
          userEmail: 'owner@example.com',
          emailVerified: true,
          owner: '',
        ),
        isFalse,
      );
      expect(
        ProfileService.isOwnerEmail('owner@example.com', owner: ''),
        isFalse,
      );
    });

    test('matching configured owner email retains seeding behavior', () {
      expect(
        ProfileService.shouldSeedOwnerProfile(
          accountType: AccountType.freelancer,
          userEmail: 'Owner@Example.com',
          emailVerified: true,
          owner: 'owner@example.com',
        ),
        isTrue,
      );
      expect(
        ProfileService.isOwnerEmail(
          'owner@example.com',
          owner: 'owner@example.com',
        ),
        isTrue,
      );
    });

    test('other users do not receive owner-specific portfolio defaults', () {
      expect(
        ProfileService.shouldSeedOwnerProfile(
          accountType: AccountType.freelancer,
          userEmail: 'someone-else@example.com',
          emailVerified: true,
          owner: 'owner@example.com',
        ),
        isFalse,
      );
      expect(
        ProfileService.shouldSeedOwnerProfile(
          accountType: AccountType.client,
          userEmail: 'owner@example.com',
          emailVerified: true,
          owner: 'owner@example.com',
        ),
        isFalse,
      );
      expect(
        ProfileService.shouldSeedOwnerProfile(
          accountType: AccountType.freelancer,
          userEmail: 'owner@example.com',
          emailVerified: false,
          owner: 'owner@example.com',
        ),
        isFalse,
      );
    });
  });
}
