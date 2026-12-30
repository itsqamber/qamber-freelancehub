import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:freelancehub/auth_service.dart';
import 'package:freelancehub/firebase_options.dart';
import 'package:freelancehub/models/account_type.dart';
import 'package:freelancehub/models/chat_conversation.dart';
import 'package:freelancehub/models/job_post.dart';
import 'package:freelancehub/models/job_proposal.dart';
import 'package:freelancehub/services/chat_service.dart';
import 'package:freelancehub/services/job_service.dart';
import 'package:freelancehub/services/notification_service.dart';
import 'package:freelancehub/services/profile_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseAuth auth;
  late FirebaseFirestore firestore;
  late AuthService authService;
  late ProfileService profileService;
  late JobService jobs;
  late ChatService chats;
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
    chats = ChatService(auth: auth, firestore: firestore);
  });

  setUp(() async => auth.signOut());
  tearDown(() async => auth.signOut());

  Future<({String email, String password})> createAccount(
    AccountType type,
  ) async {
    sequence++;
    final email =
        'notif-${DateTime.now().microsecondsSinceEpoch}-$sequence@example.com';
    final password = 'Notif${DateTime.now().microsecondsSinceEpoch}A!';
    await authService.signUp(email: email, password: password);
    await profileService.loadOrCreateProfile(type);
    return (email: email, password: password);
  }

  JobDraft makeDraft() => JobDraft(
    title: 'Notification test job',
    description: 'A job used to test the notification system.',
    category: 'App Development',
    budget: 500,
    budgetType: JobBudgetType.fixed,
    deadline: DateTime.now().add(const Duration(days: 30)),
    requiredSkills: const ['Flutter'],
  );

  Future<DocumentSnapshot<Map<String, dynamic>>> getNotif(
    String uid,
    String notifId,
  ) => firestore
      .collection('notifications')
      .doc(uid)
      .collection('items')
      .doc(notifId)
      .get();

  // ─── 1. Proposal-received notification ───────────────────────────────────

  testWidgets(
    'submitting a proposal creates a proposalReceived notification for the client',
    (tester) async {
      final client = await createAccount(AccountType.client);
      final clientUid = auth.currentUser!.uid;
      final jobId = await jobs.createJob(makeDraft());

      await auth.signOut();
      await createAccount(AccountType.freelancer);
      final freelancerUid = auth.currentUser!.uid;

      await jobs.submitProposal(
        jobId: jobId,
        coverLetter: 'I can deliver this project.',
        proposedPrice: 450,
        deliveryDays: 14,
      );

      // Freelancer cannot read the client's notification (still signed in as
      // freelancer at this point).
      final notifId = 'proposal_${jobId}_$freelancerUid';
      await expectLater(
        getNotif(clientUid, notifId),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );

      // Client can read their own notification and it has the correct shape.
      await auth.signOut();
      await authService.login(email: client.email, password: client.password);
      final notif = await getNotif(clientUid, notifId);
      expect(notif.exists, isTrue);
      final data = notif.data()!;
      expect(data['type'], 'proposalReceived');
      expect(data['recipientUid'], clientUid);
      expect(data['referenceId'], jobId);
      expect(data['isRead'], false);
    },
  );

  // ─── 2. Proposal-accepted notification ───────────────────────────────────

  testWidgets(
    'accepting a proposal creates a proposalAccepted notification for the freelancer',
    (tester) async {
      final client = await createAccount(AccountType.client);
      final clientUid = auth.currentUser!.uid;
      final jobId = await jobs.createJob(makeDraft());

      await auth.signOut();
      final freelancer = await createAccount(AccountType.freelancer);
      final freelancerUid = auth.currentUser!.uid;
      await jobs.submitProposal(
        jobId: jobId,
        coverLetter: 'Ready to start.',
        proposedPrice: 480,
        deliveryDays: 10,
      );

      await auth.signOut();
      await authService.login(email: client.email, password: client.password);
      await jobs.setProposalStatus(
        jobId: jobId,
        freelancerId: freelancerUid,
        status: ProposalStatus.accepted,
      );

      // Client cannot read the freelancer's notification.
      final notifId = 'status_${jobId}_$freelancerUid';
      await expectLater(
        getNotif(freelancerUid, notifId),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );

      // Freelancer can read their own notification.
      await auth.signOut();
      await authService.login(
        email: freelancer.email,
        password: freelancer.password,
      );
      final notif = await getNotif(freelancerUid, notifId);
      expect(notif.exists, isTrue);
      final data = notif.data()!;
      expect(data['type'], 'proposalAccepted');
      expect(data['recipientUid'], freelancerUid);
      expect(data['referenceId'], jobId);
      expect(data['isRead'], false);

      // Suppress unused variable warning.
      expect(clientUid, isNotEmpty);
    },
  );

  // ─── 3. Proposal-rejected notification ───────────────────────────────────

  testWidgets(
    'rejecting a proposal creates a proposalRejected notification for the freelancer',
    (tester) async {
      final client = await createAccount(AccountType.client);
      final clientUid = auth.currentUser!.uid;
      final jobId = await jobs.createJob(makeDraft());

      await auth.signOut();
      final freelancer = await createAccount(AccountType.freelancer);
      final freelancerUid = auth.currentUser!.uid;
      await jobs.submitProposal(
        jobId: jobId,
        coverLetter: 'I am interested.',
        proposedPrice: 490,
        deliveryDays: 12,
      );

      await auth.signOut();
      await authService.login(email: client.email, password: client.password);
      await jobs.setProposalStatus(
        jobId: jobId,
        freelancerId: freelancerUid,
        status: ProposalStatus.rejected,
      );

      // Client cannot read the freelancer's notification.
      final notifId = 'status_${jobId}_$freelancerUid';
      await expectLater(
        getNotif(freelancerUid, notifId),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );

      // Freelancer can read their own notification.
      await auth.signOut();
      await authService.login(
        email: freelancer.email,
        password: freelancer.password,
      );
      final notif = await getNotif(freelancerUid, notifId);
      expect(notif.exists, isTrue);
      final data = notif.data()!;
      expect(data['type'], 'proposalRejected');
      expect(data['recipientUid'], freelancerUid);
      expect(data['referenceId'], jobId);
      expect(data['isRead'], false);

      // Suppress unused variable warning.
      expect(clientUid, isNotEmpty);
    },
  );

  // ─── 4. Message-received notification ────────────────────────────────────

  testWidgets(
    'sending a message creates a messageReceived notification for the other participant',
    (tester) async {
      final client = await createAccount(AccountType.client);
      final clientUid = auth.currentUser!.uid;
      final jobId = await jobs.createJob(makeDraft());

      await auth.signOut();
      final freelancer = await createAccount(AccountType.freelancer);
      final freelancerUid = auth.currentUser!.uid;
      await jobs.submitProposal(
        jobId: jobId,
        coverLetter: 'Ready to work.',
        proposedPrice: 460,
        deliveryDays: 8,
      );

      await auth.signOut();
      await authService.login(email: client.email, password: client.password);
      await jobs.setProposalStatus(
        jobId: jobId,
        freelancerId: freelancerUid,
        status: ProposalStatus.accepted,
      );

      final chatId = ChatConversation.idFor(
        jobId: jobId,
        freelancerUid: freelancerUid,
      );
      await chats.sendMessage(chatId: chatId, text: 'Welcome aboard!');

      // Client cannot read the freelancer's notification collection.
      await expectLater(
        firestore
            .collection('notifications')
            .doc(freelancerUid)
            .collection('items')
            .get(),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );

      // Freelancer receives the notification.
      await auth.signOut();
      await authService.login(
        email: freelancer.email,
        password: freelancer.password,
      );
      final notifSnapshot = await firestore
          .collection('notifications')
          .doc(freelancerUid)
          .collection('items')
          .where('type', isEqualTo: 'messageReceived')
          .where('referenceId', isEqualTo: chatId)
          .get();
      expect(notifSnapshot.docs, hasLength(1));
      final data = notifSnapshot.docs.first.data();
      expect(data['recipientUid'], freelancerUid);
      expect(data['isRead'], false);
      expect(data['body'], contains('Welcome aboard!'));

      // Freelancer sends a reply — client receives a notification.
      await chats.sendMessage(chatId: chatId, text: 'Thanks, starting now.');

      await auth.signOut();
      await authService.login(email: client.email, password: client.password);
      final clientNotifSnapshot = await firestore
          .collection('notifications')
          .doc(clientUid)
          .collection('items')
          .where('type', isEqualTo: 'messageReceived')
          .where('referenceId', isEqualTo: chatId)
          .get();
      expect(clientNotifSnapshot.docs, hasLength(1));
      expect(
        clientNotifSnapshot.docs.first.data()['recipientUid'],
        clientUid,
      );

      // Freelancer cannot read the client's notification collection.
      await auth.signOut();
      await authService.login(
        email: freelancer.email,
        password: freelancer.password,
      );
      await expectLater(
        firestore
            .collection('notifications')
            .doc(clientUid)
            .collection('items')
            .get(),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );
    },
  );

  // ─── 5. isRead update ────────────────────────────────────────────────────

  testWidgets(
    'owner can mark a notification as read; non-owner cannot',
    (tester) async {
      final client = await createAccount(AccountType.client);
      final clientUid = auth.currentUser!.uid;
      final jobId = await jobs.createJob(makeDraft());

      await auth.signOut();
      final freelancer = await createAccount(AccountType.freelancer);
      final freelancerUid = auth.currentUser!.uid;
      await jobs.submitProposal(
        jobId: jobId,
        coverLetter: 'Proposal for read test.',
        proposedPrice: 400,
        deliveryDays: 7,
      );

      // Client marks their own notification as read.
      await auth.signOut();
      await authService.login(email: client.email, password: client.password);
      final notifId = 'proposal_${jobId}_$freelancerUid';
      final notifService = NotificationService(auth: auth, firestore: firestore);
      await notifService.markAsRead(notifId);
      final updated = await getNotif(clientUid, notifId);
      expect(updated.data()!['isRead'], true);

      // Freelancer cannot update the client's notification.
      await auth.signOut();
      await authService.login(
        email: freelancer.email,
        password: freelancer.password,
      );
      await expectLater(
        firestore
            .collection('notifications')
            .doc(clientUid)
            .collection('items')
            .doc(notifId)
            .update({'isRead': true}),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );
    },
  );

  // ─── 6. Forged notification is rejected ──────────────────────────────────

  testWidgets(
    'a user cannot forge a notification for another user without the triggering write',
    (tester) async {
      final client = await createAccount(AccountType.client);
      final clientUid = auth.currentUser!.uid;
      final jobId = await jobs.createJob(makeDraft());

      await auth.signOut();
      await createAccount(AccountType.freelancer);

      // Freelancer tries to write a fake notification directly to the client's
      // collection without a corresponding proposal write in the same batch.
      await expectLater(
        firestore
            .collection('notifications')
            .doc(clientUid)
            .collection('items')
            .doc('forged_notif')
            .set({
              'type': 'proposalReceived',
              'title': 'Fake',
              'body': 'Forged notification.',
              'recipientUid': clientUid,
              'referenceId': jobId,
              'isRead': false,
              'createdAt': FieldValue.serverTimestamp(),
            }),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );

      // Suppress unused variable warning.
      expect(client.email, isNotEmpty);
    },
  );

  // ─── 7. Self-notification is rejected ────────────────────────────────────

  testWidgets(
    'a user cannot create a notification where they are both sender and recipient',
    (tester) async {
      final client = await createAccount(AccountType.client);
      final clientUid = auth.currentUser!.uid;
      final jobId = await jobs.createJob(makeDraft());

      await expectLater(
        firestore
            .collection('notifications')
            .doc(clientUid)
            .collection('items')
            .doc('self_notif')
            .set({
              'type': 'proposalReceived',
              'title': 'Self',
              'body': 'Self-notification attempt.',
              'recipientUid': clientUid,
              'referenceId': jobId,
              'isRead': false,
              'createdAt': FieldValue.serverTimestamp(),
            }),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );

      // Suppress unused variable warning.
      expect(client.email, isNotEmpty);
    },
  );

  // ─── 8. Duplicate proposal notification is idempotent ────────────────────

  testWidgets(
    'submitting a proposal twice does not create a second notification',
    (tester) async {
      final client = await createAccount(AccountType.client);
      final clientUid = auth.currentUser!.uid;
      final jobId = await jobs.createJob(makeDraft());

      await auth.signOut();
      await createAccount(AccountType.freelancer);
      final freelancerUid = auth.currentUser!.uid;

      await jobs.submitProposal(
        jobId: jobId,
        coverLetter: 'First and only proposal.',
        proposedPrice: 420,
        deliveryDays: 9,
      );

      // Second submit is rejected by the service layer.
      await expectLater(
        jobs.submitProposal(
          jobId: jobId,
          coverLetter: 'Duplicate attempt.',
          proposedPrice: 420,
          deliveryDays: 9,
        ),
        throwsA(isA<JobServiceException>()),
      );

      // Exactly one notification exists for the client.
      await auth.signOut();
      await authService.login(email: client.email, password: client.password);
      final snapshot = await firestore
          .collection('notifications')
          .doc(clientUid)
          .collection('items')
          .where('type', isEqualTo: 'proposalReceived')
          .where('referenceId', isEqualTo: jobId)
          .get();
      expect(snapshot.docs, hasLength(1));

      // Suppress unused variable warning.
      expect(freelancerUid, isNotEmpty);
    },
  );
}
