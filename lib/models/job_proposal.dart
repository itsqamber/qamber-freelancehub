import 'package:cloud_firestore/cloud_firestore.dart';

enum ProposalStatus { pending, accepted, rejected }

class JobProposal {
  const JobProposal({
    required this.freelancerId,
    required this.coverLetter,
    required this.proposedPrice,
    required this.deliveryDays,
    required this.submittedAt,
    required this.status,
  });

  final String freelancerId;
  final String coverLetter;
  final double proposedPrice;
  final int deliveryDays;
  final DateTime submittedAt;
  final ProposalStatus status;

  factory JobProposal.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;
    return JobProposal(
      freelancerId: data['freelancerId'] as String,
      coverLetter: data['coverLetter'] as String,
      proposedPrice: (data['proposedPrice'] as num).toDouble(),
      deliveryDays: data['deliveryDays'] as int,
      submittedAt: (data['submittedAt'] as Timestamp).toDate(),
      status: ProposalStatus.values.byName(data['status'] as String),
    );
  }
}
