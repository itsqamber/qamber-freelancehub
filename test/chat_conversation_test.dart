import 'package:flutter_test/flutter_test.dart';
import 'package:freelancehub/models/chat_conversation.dart';

void main() {
  test('v2 IDs distinguish pairs that collide with the legacy delimiter', () {
    const firstJobId = 'job_alpha';
    const firstFreelancerUid = 'freelancer_beta';
    const secondJobId = 'job';
    const secondFreelancerUid = 'alpha_freelancer_beta';

    expect(
      ChatConversation.legacyIdFor(
        jobId: firstJobId,
        freelancerUid: firstFreelancerUid,
      ),
      ChatConversation.legacyIdFor(
        jobId: secondJobId,
        freelancerUid: secondFreelancerUid,
      ),
    );
    expect(
      ChatConversation.idFor(
        jobId: firstJobId,
        freelancerUid: firstFreelancerUid,
      ),
      isNot(
        ChatConversation.idFor(
          jobId: secondJobId,
          freelancerUid: secondFreelancerUid,
        ),
      ),
    );
    expect(
      ChatConversation.idFor(
        jobId: firstJobId,
        freelancerUid: firstFreelancerUid,
      ),
      ChatConversation.idFor(
        jobId: firstJobId,
        freelancerUid: firstFreelancerUid,
      ),
    );
  });
}
