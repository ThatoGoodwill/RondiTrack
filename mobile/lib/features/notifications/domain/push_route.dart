/// A push is only a hint to fetch authenticated data, never the data itself.
/// The lock screen receives no name, amount or decision.
final class PushRoute {
  const PushRoute(this.stokvelId, this.cycleId);
  final String stokvelId;
  final String cycleId;

  String get location => '/stokvels/$stokvelId/cycles/$cycleId';

  static PushRoute? parse(Map<String, String> data) {
    const types = {
      'contribution_updated',
      'cycle_updated',
      'payout_updated',
    };
    if (!types.contains(data['type'])) return null;
    const uuidPattern =
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
    final uuid = RegExp(uuidPattern);
    final stokvelId = data['stokvelId'];
    final cycleId = data['cycleId'];
    if (stokvelId == null || cycleId == null ||
        !uuid.hasMatch(stokvelId) || !uuid.hasMatch(cycleId)) return null;
    if (data.keys.any((key) =>
        !const {'type', 'stokvelId', 'cycleId'}.contains(key))) return null;
    return PushRoute(stokvelId, cycleId);
  }
}
