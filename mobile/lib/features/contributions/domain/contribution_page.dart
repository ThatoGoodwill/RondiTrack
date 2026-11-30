import '../../home/domain/models.dart';

class ContributionPage {
  const ContributionPage(this.items, this.nextPageToken);
  final List<ContributionEntry> items;
  final String? nextPageToken;
}

class ContributionFilters {
  const ContributionFilters({this.cycleId, this.memberId, this.fromUtc,
    this.toUtc, this.status});
  final String? cycleId;
  final String? memberId;
  final DateTime? fromUtc;
  final DateTime? toUtc;
  final String? status;

  bool get isActive => cycleId != null || memberId != null ||
    fromUtc != null || toUtc != null || status != null;
}
