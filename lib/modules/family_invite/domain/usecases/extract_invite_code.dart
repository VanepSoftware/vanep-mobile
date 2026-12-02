/// The code from what the family typed or pasted: the bare code, or the
/// invite link (`https://vanep.com.br/convite/{code}`).
String extractInviteCode(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return '';
  final withoutQuery = text.split(RegExp('[?#]')).first;
  final segments = withoutQuery.split('/').where((part) => part.isNotEmpty);
  return segments.isEmpty ? '' : segments.last;
}
