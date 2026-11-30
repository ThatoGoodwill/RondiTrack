import '../../home/domain/models.dart';

final class ContributionPage {
  const ContributionPage(this.rows, this.nextPageToken);
  final List<ContributionEntry> rows;
  final String? nextPageToken;
}
