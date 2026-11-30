/// Push payloads contain opaque IDs only, never amount, name or decision.
/// Fetching the routed cycle still requires the user's normal membership.
String? routeFromPush(Map<String, String> data) {
  if (data.keys.toSet().difference(
    {'type', 'stokvelId', 'cycleId'}).isNotEmpty) return null;
  if (data['type'] != 'contribution_updated') return null;
  final stokvel = data['stokvelId'];
  final cycle = data['cycleId'];
  final uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
  if (stokvel == null || cycle == null ||
      !uuid.hasMatch(stokvel) || !uuid.hasMatch(cycle)) return null;
  return '/stokvels/$stokvel/cycles/$cycle';
}

const publicNotificationTitle = 'RondiTrack';
const publicNotificationBody = 'There is an update on your stokvel.';
