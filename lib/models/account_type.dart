enum AccountType { client, freelancer }

extension AccountTypeDetails on AccountType {
  String get label => switch (this) {
    AccountType.client => 'Client',
    AccountType.freelancer => 'Freelancer',
  };

  String get description => switch (this) {
    AccountType.client => 'Find skilled people for your projects',
    AccountType.freelancer => 'Showcase your skills and find work',
  };
}
