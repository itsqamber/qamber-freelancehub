import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:freelancehub/auth_service.dart';
import 'package:freelancehub/firebase_options.dart';
import 'package:freelancehub/models/account_type.dart';
import 'package:freelancehub/models/job_post.dart';
import 'package:freelancehub/models/job_proposal.dart';
import 'package:freelancehub/services/job_service.dart';
import 'package:freelancehub/services/profile_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseAuth auth;
  late FirebaseFirestore firestore;
  late AuthService authService;
  late ProfileService profileService;
  late JobService jobs;
  var sequence = 0;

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
    jobs = JobService(auth: auth, firestore: firestore);
  });

  setUp(() async => auth.signOut());
  tearDown(() async => auth.signOut());

  Future<({String email, String password})> createAccount(
    AccountType type,
  ) async {
    sequence++;
    final email =
        'job-proposal-${DateTime.now().microsecondsSinceEpoch}-$sequence@example.com';
    final password = 'Emu${DateTime.now().microsecondsSinceEpoch}A!';
    await authService.signUp(email: email, password: password);
    await profileService.loadOrCreateProfile(type);
    return (email: email, password: password);
  }

  JobDraft jobDraft({String title = 'Create a Flutter customer portal'}) =>
      JobDraft(
        title: title,
        description: 'Build a responsive customer portal with authentication.',
        category: 'App Development',
        budget: 1200,
        budgetType: JobBudgetType.fixed,
        deadline: DateTime.now().add(const Duration(days: 30)),
        requiredSkills: const ['Flutter', 'Firebase'],
      );

  testWidgets('client creates a job and freelancer can browse it', (
    tester,
  ) async {
    await createAccount(AccountType.client);
    final jobId = await jobs.createJob(jobDraft());
    await jobs.updateJob(
      jobId,
      jobDraft(title: 'Updated Flutter customer portal'),
    );
    expect(
      (await jobs.loadJob(jobId)).title,
      'Updated Flutter customer portal',
    );
    final closedJobId = await jobs.createJob(
      jobDraft(title: 'A job that will be closed'),
    );
    await jobs.closeJob(closedJobId);
    final myJobs = await jobs.loadMyJobs();
    expect(myJobs, hasLength(2));
    expect(myJobs.singleWhere((job) => job.id == jobId).status, JobStatus.open);
    expect(
      myJobs.singleWhere((job) => job.id == closedJobId).status,
      JobStatus.closed,
    );

    await auth.signOut();
    await createAccount(AccountType.freelancer);
    final openJobs = await jobs.loadOpenJobs();
    expect(openJobs.any((job) => job.id == jobId), isTrue);
    expect(openJobs.any((job) => job.id == closedJobId), isFalse);
  });

  testWidgets('rules reject a job whose required skills contain non-strings', (
    tester,
  ) async {
    await createAccount(AccountType.client);
    await expectLater(
      firestore.collection('jobs').add({
        'clientId': auth.currentUser!.uid,
        'title': 'Invalid skill data',
        'description': 'This payload intentionally has a malformed skill.',
        'category': 'App Development',
        'budget': 100,
        'budgetType': 'fixed',
        'deadline': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 10)),
        ),
        'requiredSkills': ['Flutter', 12],
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }),
      throwsA(
        isA<FirebaseException>().having(
          (error) => error.code,
          'code',
          'permission-denied',
        ),
      ),
    );
  });

  testWidgets('rules restrict job and proposal creation by account role', (
    tester,
  ) async {
    await createAccount(AccountType.client);
    final jobId = await jobs.createJob(jobDraft(title: 'Role creation checks'));
    final clientId = auth.currentUser!.uid;
    await expectLater(
      firestore
          .collection('jobs')
          .doc(jobId)
          .collection('proposals')
          .doc(clientId)
          .set({
            'jobId': jobId,
            'freelancerId': clientId,
            'coverLetter': 'A Client cannot create a Freelancer proposal.',
            'proposedPrice': 100,
            'deliveryDays': 5,
            'submittedAt': FieldValue.serverTimestamp(),
            'status': 'pending',
          }),
      throwsA(isA<FirebaseException>()),
    );

    await auth.signOut();
    await createAccount(AccountType.freelancer);
    final freelancerId = auth.currentUser!.uid;
    await expectLater(
      firestore.collection('jobs').add({
        'clientId': freelancerId,
        'title': 'A Freelancer cannot create this job',
        'description': 'This write must be rejected by the Client role rule.',
        'category': 'App Development',
        'budget': 100,
        'budgetType': 'fixed',
        'deadline': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 10)),
        ),
        'requiredSkills': ['Flutter'],
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }),
      throwsA(isA<FirebaseException>()),
    );
  });

  testWidgets('proposal submission is private and cannot be duplicated', (
    tester,
  ) async {
    await createAccount(AccountType.client);
    final jobId = await jobs.createJob(jobDraft());
    await auth.signOut();
    await createAccount(AccountType.freelancer);
    final firstFreelancerId = auth.currentUser!.uid;

    await jobs.submitProposal(
      jobId: jobId,
      coverLetter: 'I can deliver the portal with a tested Flutter workflow.',
      proposedPrice: 1100,
      deliveryDays: 14,
    );
    final proposal = await jobs.loadMyProposal(jobId);
    expect(proposal?.status, ProposalStatus.pending);
    await expectLater(
      jobs.submitProposal(
        jobId: jobId,
        coverLetter: 'A second proposal should not be accepted.',
        proposedPrice: 1000,
        deliveryDays: 12,
      ),
      throwsA(isA<JobServiceException>()),
    );

    await auth.signOut();
    await createAccount(AccountType.freelancer);
    await expectLater(
      firestore
          .collection('jobs')
          .doc(jobId)
          .collection('proposals')
          .doc(firstFreelancerId)
          .get(),
      throwsA(
        isA<FirebaseException>().having(
          (error) => error.code,
          'code',
          'permission-denied',
        ),
      ),
    );
  });

  testWidgets('only the job owner can manage proposal status', (tester) async {
    final owner = await createAccount(AccountType.client);
    final jobId = await jobs.createJob(
      jobDraft(title: 'Owner permission check'),
    );
    await auth.signOut();
    await createAccount(AccountType.freelancer);
    final freelancerId = auth.currentUser!.uid;
    await jobs.submitProposal(
      jobId: jobId,
      coverLetter: 'I can complete the requested scope.',
      proposedPrice: 950,
      deliveryDays: 10,
    );
    await expectLater(
      firestore
          .collection('jobs')
          .doc(jobId)
          .collection('proposals')
          .doc(freelancerId)
          .update({'status': 'accepted'}),
      throwsA(
        isA<FirebaseException>().having(
          (error) => error.code,
          'code',
          'permission-denied',
        ),
      ),
    );

    await auth.signOut();
    await createAccount(AccountType.freelancer);
    final secondFreelancerId = auth.currentUser!.uid;
    await jobs.submitProposal(
      jobId: jobId,
      coverLetter: 'I can complete this scope with a clear delivery plan.',
      proposedPrice: 1000,
      deliveryDays: 12,
    );

    await auth.signOut();
    await authService.login(email: owner.email, password: owner.password);
    final proposals = await jobs.loadProposalsForJob(jobId);
    expect(proposals, hasLength(2));
    await jobs.setProposalStatus(
      jobId: jobId,
      freelancerId: freelancerId,
      status: ProposalStatus.accepted,
    );
    await jobs.setProposalStatus(
      jobId: jobId,
      freelancerId: secondFreelancerId,
      status: ProposalStatus.rejected,
    );
    final updatedProposals = await jobs.loadProposalsForJob(jobId);
    expect(
      updatedProposals
          .singleWhere((proposal) => proposal.freelancerId == freelancerId)
          .status,
      ProposalStatus.accepted,
    );
    expect(
      updatedProposals
          .singleWhere(
            (proposal) => proposal.freelancerId == secondFreelancerId,
          )
          .status,
      ProposalStatus.rejected,
    );
  });

  testWidgets('other clients cannot read or close another client job', (
    tester,
  ) async {
    await createAccount(AccountType.client);
    final jobId = await jobs.createJob(jobDraft(title: 'Private owner action'));
    await auth.signOut();
    await createAccount(AccountType.client);

    await expectLater(
      firestore.collection('jobs').doc(jobId).get(),
      throwsA(
        isA<FirebaseException>().having(
          (error) => error.code,
          'code',
          'permission-denied',
        ),
      ),
    );
    await expectLater(jobs.closeJob(jobId), throwsA(isA<FirebaseException>()));
  });
}
