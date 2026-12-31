// MeshCore Open TAK: MECP lines this app sends (lib/mecp/), so people outside
// the team can read a team SOS in any MECP client.

import 'dart:convert';

/// The callsign convention's form of [callsign] (§6.1: `~` and up to 12
/// letters, digits and `/`), or null if nothing is left of it.
String? mecpCallsign(String callsign) {
  final parts = callsign
      .split('/')
      .map((p) => p.replaceAll(RegExp(r'[^A-Za-z0-9]'), ''))
      .where((p) => p.isNotEmpty)
      .toList();
  var s = parts.join('/');
  if (s.length > 12) s = s.substring(0, 12);
  s = s.replaceAll(RegExp(r'/+$'), '');
  return s.isEmpty ? null : s.toUpperCase();
}

/// Trims [s] to at most [maxBytes] of UTF-8 without splitting a character.
String _fitBytes(String s, int maxBytes) {
  if (utf8.encode(s).length <= maxBytes) return s;
  final runes = s.runes.toList();
  while (runes.isNotEmpty &&
      utf8.encode(String.fromCharCodes(runes)).length > maxBytes) {
    runes.removeLast();
  }
  return String.fromCharCodes(runes);
}

/// [text] as one line for the wire (§6.1): control characters, line breaks
/// and Unicode spaces become single spaces. A byte-order mark, which must
/// not be sent, is dropped, never turned into a space.
String _oneLine(String text) => text
    .replaceAll('\uFEFF', '')
    .replaceAll(RegExp(r'[\s\x00-\x1F\x7F\u0085]+'), ' ')
    .trim();

/// A team SOS as an MECP MAYDAY: C01 (send rescue), P05 (at GPS
/// coordinates) with the position when there is one, the callsign, and
/// [note]. At most [maxBytes] (MECP's limit is 200; a channel may allow
/// less).
String mecpSosLine({
  double? lat,
  double? lon,
  String callsign = '',
  String note = '',
  int maxBytes = 200,
}) {
  final hasPos = lat != null && lon != null;
  final call = mecpCallsign(callsign);
  final head = [
    hasPos ? 'MECP/0/C01 P05' : 'MECP/0/C01',
    if (hasPos) '${lat.toStringAsFixed(5)},${lon.toStringAsFixed(5)}',
    if (call != null) '~$call',
  ].join(' ');
  final limit = maxBytes > 200 ? 200 : maxBytes;
  final text = _oneLine(note);
  if (text.isEmpty) return head;
  final room = limit - utf8.encode(head).length - 1;
  if (room <= 0) return head;
  final fitted = _fitBytes(text, room).trim();
  return fitted.isEmpty ? head : '$head $fitted';
}

/// The all-clear after a team SOS: R07 (situation resolved), callsign.
String mecpAllClearLine({String callsign = ''}) {
  final call = mecpCallsign(callsign);
  return call == null ? 'MECP/3/R07' : 'MECP/3/R07 ~$call';
}
