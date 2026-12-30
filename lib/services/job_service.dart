import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/account_type.dart';
import '../models/app_notification.dart';
import '../models/chat_conversation.dart';
import '../models/job_post.dart';
import '../models/job_proposal.dart';

class JobService {
  JobService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _jobs =>
      _firestore.collection('jobs');

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const JobServiceException('Sign in to continue.');
    }
    return uid;
  }

  Future<void> _requireRole(AccountType role) async {
    final account = await _firestore.collection('users').doc(_uid).get();
    if (account.data()?['accountType'] != role.name) {
      throw JobServiceException(
        'This action is available to ${role.label.toLowerCase()} accounts.',
      );
    }
  }

  Future<List<JobPost>> loadOpenJobs() async {
    await _requireRole(AccountType.freelancer);
    final snapshot = await _jobs.where('status', isEqualTo: 'open').get();
    final jobs = snapshot.docs.map(JobPost.fromDocument).toList();
    jobs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return jobs;
  }

  Future<List<JobPost>> loadMyJobs() async {
    await _requireRole(AccountType.client);
    final snapshot = await _jobs.where('clientId', isEqualTo: _uid).get();
    final jobs = snapshot.docs.map(JobPost.fromDocument).toList();
    jobs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return jobs;
  }

  Future<JobPost> loadJob(String jobId) async {
    final document = await _jobs.doc(jobId).get();
    if (!document.exists) {
      throw const JobServiceException('This job is no longer available.');
    }
    return JobPost.fromDocument(document);
  }

  Future<String> createJob(JobDraft draft) async {
    await _requireRole(AccountType.client);
    final error = draft.validate();
    if (error != null) {
      throw JobServiceException(error);
    }
    final document = _jobs.doc();
    await document.set({
      ...draft.toFirestore(clientId: _uid),
      'status': JobStatus.open.name,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return document.id;
  }

  Future<void> updateJob(String jobId, JobDraft draft) async {
    await _requireRole(AccountType.client);
    final error = draft.validate();
    if (error != null) {
      throw JobServiceException(error);
    }
    final reference = _jobs.doc(jobId);
    await _firestore.runTransaction((transaction) async {
      final current = await transaction.get(reference);
      if (!current.exists || current.data()?['clientId'] != _uid) {
        throw const JobServiceException('You can only edit your own jobs.');
      }
      if (current.data()?['status'] != JobStatus.open.name) {
        throw const JobServiceException('Closed jobs cannot be edited.');
      }
      transaction.update(reference, {
        ...draft.toFirestore(clientId: _uid),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> closeJob(String jobId) async {
    await _requireRole(AccountType.client);
    final reference = _jobs.doc(jobId);
    await _firestore.runTransaction((transaction) async {
      final current = await transaction.get(reference);
      if (!current.exists || current.data()?['clientId'] != _uid) {
        throw const JobServiceException('You can only close your own jobs.');
      }
      if (current.data()?['status'] != JobStatus.open.name) {
        throw const JobServiceException('This job is already closed.');
      }
      transaction.update(reference, {
        'status': JobStatus.closed.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  DocumentReference<Map<String, dynamic>> _proposal(String jobId, String uid) =>
      _jobs.doc(jobId).collection('proposals').doc(uid);

  Future<JobProposal?> loadMyProposal(String jobId) async {
    await _requireRole(AccountType.freelancer);
    final proposal = await _proposal(jobId, _uid).get();
    return proposal.exists ? JobProposal.fromDocument(proposal) : null;
  }

  Future<void> submitProposal({
    required String jobId,
    required String coverLetter,
    required double proposedPrice,
    required int deliveryDays,
  }) async {
    await _requireRole(AccountType.freelancer);
    final trimmedLetter = coverLetter.trim();
    if (trimmedLetter.isEmpty || trimmedLetter.length > 5000) {
      throw const JobServiceException(
        'Enter a cover letter of up to 5,000 characters.',
      );
    }
    if (!proposedPrice.isFinite ||
        proposedPrice <= 0 ||
        proposedPrice > 1000000000) {
      throw const JobServiceException(
        'Enter a valid proposed price greater than zero.',
      );
    }
    if (deliveryDays < 1 || deliveryDays > 3650) {
      throw const JobServiceException(
        'Delivery time must be between 1 and 3,650 days.',
      );
    }

    final jobReference = _jobs.doc(jobId);
    final proposalReference = _proposal(jobId, _uid);
    if ((await proposalReference.get()).exists) {
      throw const JobServiceException(
        'You have already submitted a proposal for this job.',
      );
    }
    await _firestore.runTransaction((transaction) async {
      final job = await transaction.get(jobReference);
      final existing = await transaction.get(proposalReference);
      if (!job.exists || job.data()?['status'] != JobStatus.open.name) {
        throw const JobServiceException('This job is not open for proposals.');
      }
      if (job.data()?['clientId'] == _uid) {
        throw const JobServiceException(
          'You cannot submit a proposal to your own job.',
        );
      }
      if (existing.exists) {
        throw const JobServiceException(
          'You have already submitted a proposal for this job.',
        );
      }
      transaction.set(proposalReference, {
        'jobId': jobId,
        'freelancerId': _uid,
        'coverLetter': trimmedLetter,
        'proposedPrice': proposedPrice,
        'deliveryDays': deliveryDays,
        'submittedAt': FieldValue.serverTimestamp(),
        'status': ProposalStatus.pending.name,
      });

      final clientUid = job.data()?['clientId'] as String;
      final notifReference = _firestore
          .collection('notifications')
          .doc(clientUid)
          .collection('items')
          .doc('proposal_${jobId}_$_uid');
      transaction.set(notifReference, AppNotification.toFirestore(
        type: NotificationType.proposalReceived,
        title: 'New proposal received',
        body: 'A freelancer submitted a proposal for "${job.data()?['title']}".',
        recipientUid: clientUid,
        referenceId: jobId,
      ));
    });
  }

  Future<List<JobProposal>> loadProposalsForJob(String jobId) async {
    await _requireRole(AccountType.client);
    final job = await _jobs.doc(jobId).get();
    if (!job.exists || job.data()?['clientId'] != _uid) {
      throw const JobServiceException(
        'You can only view proposals for your own jobs.',
      );
    }
    final snapshot = await _jobs.doc(jobId).collection('proposals').get();
    final proposals = snapshot.docs.map(JobProposal.fromDocument).toList();
    proposals.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return proposals;
  }

  Future<void> setProposalStatus({
    required String jobId,
    required String freelancerId,
    required ProposalStatus status,
  }) async {
    await _requireRole(AccountType.client);
    if (status == ProposalStatus.pending) {
      throw const JobServiceException(
        'A proposal must be accepted or rejected.',
      );
    }
    final jobReference = _jobs.doc(jobId);
    final proposalReference = _proposal(jobId, freelancerId);
    await _firestore.runTransaction((transaction) async {
      final job = await transaction.get(jobReference);
      final proposal = await transaction.get(proposalReference);
      if (!job.exists || job.data()?['clientId'] != _uid) {
        throw const JobServiceException(
          'You can only manage proposals for your own jobs.',
        );
      }
      if (!proposal.exists ||
          proposal.data()?['status'] != ProposalStatus.pending.name) {
        throw const JobServiceException(
          'Only pending proposals can be changed.',
        );
      }
      transaction.update(proposalReference, {
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final notifType = status == ProposalStatus.accepted
          ? NotificationType.proposalAccepted
          : NotificationType.proposalRejected;
      final notifTitle = status == ProposalStatus.accepted
          ? 'Proposal accepted'
          : 'Proposal rejected';
      final notifBody = status == ProposalStatus.accepted
          ? 'Your proposal for "${job.data()?['title']}" was accepted.'
          : 'Your proposal for "${job.data()?['title']}" was rejected.';
      final statusNotifReference = _firestore
          .collection('notifications')
          .doc(freelancerId)
          .collection('items')
          .doc('status_${jobId}_$freelancerId');
      transaction.set(statusNotifReference, AppNotification.toFirestore(
        type: notifType,
        title: notifTitle,
        body: notifBody,
        recipientUid: freelancerId,
        referenceId: jobId,
      ));

      if (status == ProposalStatus.accepted) {
        final clientUid = job.data()?['clientId'] as String;
        final chatReference = _firestore
            .collection('chats')
            .doc(
              ChatConversation.idFor(jobId: jobId, freelancerUid: freelancerId),
            );
        transaction.set(chatReference, {
          'jobId': jobId,
          'jobTitle': job.data()?['title'] as String,
          'clientUid': clientUid,
          'freelancerUid': freelancerId,
          'participantUids': [clientUid, freelancerId],
          'idVersion': 2,
          'lastMessage': '',
          'lastMessageId': '',
          'lastMessageAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }
}

class JobServiceException implements Exception {
  const JobServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
