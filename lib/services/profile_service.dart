import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/account_profile.dart';
import '../models/account_type.dart';

class ProfileService {
  ProfileService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  /// Owner identifier used for demo portfolio seeding and the verification
  /// prompt.
  ///
  /// Supplied at build time with `--dart-define=OWNER_EMAIL=<email>`. When it
  /// is empty (not supplied), owner-specific seeding and the owner-only prompt
  /// are disabled. Provide the value through a build/CI secret store rather
  /// than committing it to source.
  static const String ownerEmail = String.fromEnvironment('OWNER_EMAIL');

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  /// Whether [candidate] matches the configured owner email. An empty or unset
  /// configured owner never matches, which disables owner-specific behavior.
  static bool isOwnerEmail(String? candidate, {String? owner}) =>
      _matchesOwner(candidate, owner ?? ownerEmail);

  static bool _matchesOwner(String? candidate, String owner) {
    final configured = owner.trim().toLowerCase();
    if (configured.isEmpty) return false;
    final value = candidate?.trim().toLowerCase() ?? '';
    return value.isNotEmpty && value == configured;
  }

  /// Decision made before writing a demo portfolio for the signed-in user.
  static bool shouldSeedOwnerProfile({
    required AccountType accountType,
    required String? userEmail,
    required bool emailVerified,
    String? owner,
  }) {
    if (accountType != AccountType.freelancer) return false;
    if (!_matchesOwner(userEmail, owner ?? ownerEmail)) return false;
    return emailVerified;
  }

  User get _currentUser {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to open your profile.');
    return user;
  }

  DocumentReference<Map<String, dynamic>> _userDocument(String uid) =>
      _firestore.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _profileDocument(
    String uid,
    AccountType accountType,
  ) => _userDocument(uid).collection('profiles').doc(accountType.name);

  Future<AccountType?> accountTypeForCurrentUser() async {
    final document = await _userDocument(_currentUser.uid).get();
    final value = document.data()?['accountType'];
    for (final type in AccountType.values) {
      if (value == type.name) return type;
    }
    return null;
  }

  Future<AccountProfile> loadOrCreateProfile(AccountType accountType) async {
    final user = _currentUser;
    final accountDocument = _userDocument(user.uid);
    await accountDocument.set({
      'accountType': accountType.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final profileDocument = _profileDocument(user.uid, accountType);
    final snapshot = await profileDocument.get();
    final canSeedPortfolio = shouldSeedOwnerProfile(
      accountType: accountType,
      userEmail: user.email,
      emailVerified: user.emailVerified,
    );

    if (!snapshot.exists) {
      final profile = canSeedPortfolio
          ? AccountProfile.demoFreelancer()
          : AccountProfile(accountType: accountType);
      await _writeProfile(
        profileDocument,
        profile,
        portfolioDefaultsSeeded: canSeedPortfolio,
      );
      return profile;
    }

    final data = snapshot.data() ?? const <String, dynamic>{};
    final profile = AccountProfile.fromMap(data, accountType: accountType);
    if (canSeedPortfolio &&
        profile.isEmpty &&
        data['portfolioDefaultsSeeded'] != true) {
      final seededProfile = AccountProfile.demoFreelancer();
      await _writeProfile(
        profileDocument,
        seededProfile,
        portfolioDefaultsSeeded: true,
      );
      return seededProfile;
    }
    return profile;
  }

  Future<void> saveProfile(AccountProfile profile) async {
    final user = _currentUser;
    final accountType = await accountTypeForCurrentUser();
    if (accountType != profile.accountType) {
      throw StateError(
        'This profile type does not match the signed-in account.',
      );
    }
    await _writeProfile(
      _profileDocument(user.uid, profile.accountType),
      profile,
    );
  }

  Future<void> sendVerificationEmail() async {
    final user = _currentUser;
    if (!user.emailVerified) await user.sendEmailVerification();
  }

  Future<void> refreshCurrentUser() async {
    await _currentUser.reload();
  }

  Future<void> _writeProfile(
    DocumentReference<Map<String, dynamic>> reference,
    AccountProfile profile, {
    bool? portfolioDefaultsSeeded,
  }) {
    final data = <String, Object?>{
      ...profile.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (portfolioDefaultsSeeded != null) {
      data['portfolioDefaultsSeeded'] = portfolioDefaultsSeeded;
    }
    return reference.set(data, SetOptions(merge: true));
  }
}
