import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/account_profile.dart';
import '../models/account_type.dart';

class ProfileService {
  ProfileService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  static const ownerEmail = 'itsqamber@gmail.com';

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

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
    final canSeedPortfolio =
        accountType == AccountType.freelancer &&
        user.email?.trim().toLowerCase() == ownerEmail &&
        user.emailVerified;

    if (!snapshot.exists) {
      final profile = canSeedPortfolio
          ? AccountProfile.qamberFreelancer()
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
      final seededProfile = AccountProfile.qamberFreelancer();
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
