import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:freelancehub/auth_service.dart';
import 'package:freelancehub/firebase_options.dart';
import 'package:freelancehub/models/account_profile.dart';
import 'package:freelancehub/models/account_type.dart';
import 'package:freelancehub/services/profile_service.dart';

const _profileFields = <String>{
  'accountType',
  'name',
  'professionalTitle',
  'location',
  'experience',
  'email',
  'whatsapp',
  'education',
  'university',
  'previousEducation',
  'skills',
  'services',
  'portfolioCategories',
  'updatedAt',
  'portfolioDefaultsSeeded',
};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseAuth auth;
  late FirebaseFirestore firestore;
  late AuthService authService;
  late ProfileService profileService;
  var emailSequence = 0;

  setUpAll(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    auth = FirebaseAuth.instance;
    auth.useAuthEmulator('10.0.2.2', 9099);

    firestore = FirebaseFirestore.instance;
    firestore.settings = const Settings(persistenceEnabled: false);
    firestore.useFirestoreEmulator('10.0.2.2', 8080);

    authService = AuthService(firebaseAuth: auth);
    profileService = ProfileService(auth: auth, firestore: firestore);
  });

  setUp(() async {
    await auth.signOut();
  });

  tearDown(() async {
    await auth.signOut();
  });

  Future<User> createEmulatorUser() async {
    emailSequence++;
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final email =
        'freelancehub-integration-$timestamp-$emailSequence@example.com';
    final credential = await authService.signUp(
      email: email,
      password: 'EmulatorTest123!',
    );
    return credential.user!;
  }

  Future<void> expectPermissionDenied(Future<void> operation) async {
    await expectLater(
      operation,
      throwsA(
        isA<FirebaseException>().having(
          (error) => error.code,
          'code',
          'permission-denied',
        ),
      ),
    );
  }

  testWidgets('creates and loads a Freelancer profile', (tester) async {
    final user = await createEmulatorUser();

    final created = await profileService.loadOrCreateProfile(
      AccountType.freelancer,
    );
    final accountSnapshot = await firestore
        .collection('users')
        .doc(user.uid)
        .get();
    final profileSnapshot = await firestore
        .collection('users')
        .doc(user.uid)
        .collection('profiles')
        .doc('freelancer')
        .get();

    expect(created.accountType, AccountType.freelancer);
    expect(accountSnapshot.data()!.keys.toSet(), {'accountType', 'updatedAt'});
    expect(accountSnapshot.data()!['accountType'], 'freelancer');
    expect(profileSnapshot.data()!.keys.toSet(), _profileFields);
    expect(profileSnapshot.data()!['accountType'], 'freelancer');
    expect(profileSnapshot.data()!['portfolioDefaultsSeeded'], isFalse);

    final loaded = await profileService.loadOrCreateProfile(
      AccountType.freelancer,
    );
    expect(loaded.accountType, AccountType.freelancer);
    expect(loaded.isEmpty, isTrue);
  });

  testWidgets('creates and loads a Client profile', (tester) async {
    final user = await createEmulatorUser();

    final created = await profileService.loadOrCreateProfile(
      AccountType.client,
    );
    final profileSnapshot = await firestore
        .collection('users')
        .doc(user.uid)
        .collection('profiles')
        .doc('client')
        .get();

    expect(created.accountType, AccountType.client);
    expect(profileSnapshot.data()!.keys.toSet(), _profileFields);
    expect(profileSnapshot.data()!['accountType'], 'client');
    expect(profileSnapshot.data()!['portfolioDefaultsSeeded'], isFalse);

    final loaded = await profileService.loadOrCreateProfile(AccountType.client);
    expect(loaded.accountType, AccountType.client);
  });

  testWidgets('updates and reloads a profile', (tester) async {
    await createEmulatorUser();
    final original = await profileService.loadOrCreateProfile(
      AccountType.freelancer,
    );
    final updated = original.copyWith(
      name: 'Emulator Freelancer',
      professionalTitle: 'Flutter Developer',
      location: 'Test City',
      skills: const ['Flutter', 'Firebase'],
    );

    await profileService.saveProfile(updated);
    final loaded = await profileService.loadOrCreateProfile(
      AccountType.freelancer,
    );

    expect(loaded.name, 'Emulator Freelancer');
    expect(loaded.professionalTitle, 'Flutter Developer');
    expect(loaded.location, 'Test City');
    expect(loaded.skills, ['Flutter', 'Firebase']);
  });

  testWidgets('denies cross-user access and account role changes', (
    tester,
  ) async {
    final client = await createEmulatorUser();
    await profileService.loadOrCreateProfile(AccountType.client);

    await auth.signOut();
    final freelancer = await createEmulatorUser();
    await profileService.loadOrCreateProfile(AccountType.freelancer);

    final otherAccountReference = firestore.collection('users').doc(client.uid);
    await expectPermissionDenied(
      otherAccountReference.get(const GetOptions(source: Source.server)),
    );

    await expectPermissionDenied(
      firestore.collection('users').doc(freelancer.uid).update({
        'accountType': 'client',
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );

    final mismatchedClientProfile = AccountProfile(
      accountType: AccountType.client,
    );
    await expectPermissionDenied(
      firestore
          .collection('users')
          .doc(freelancer.uid)
          .collection('profiles')
          .doc('client')
          .set({
            ...mismatchedClientProfile.toMap(),
            'updatedAt': FieldValue.serverTimestamp(),
            'portfolioDefaultsSeeded': false,
          }),
    );
  });
}
