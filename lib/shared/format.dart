/// Scores are stored 1–10 and shown as 0.5–5 ("4.5").
String fmtScore(num? value) => value == null ? '–' : (value / 2).toStringAsFixed(1);

String fmtLength(int? ms) {
  if (ms == null || ms <= 0) return '';
  final seconds = (ms / 1000).round();
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

String plural(int n, String one, [String? many]) => '$n ${n == 1 ? one : (many ?? '${one}s')}';

/// 12345 -> "12,345"
String fmtCount(num? n) {
  final s = (n ?? 0).round().toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October',
  'November', 'December'];

String monthYear(int? epochSeconds) {
  if (epochSeconds == null) return '';
  final date = DateTime.fromMillisecondsSinceEpoch(epochSeconds * 1000);
  return '${_months[date.month - 1]} ${date.year}';
}

/// "just now", "5m ago", "3h ago", "2d ago", "Mar 2026" (same wording as the web).
String timeAgo(num? epochSeconds) {
  if (epochSeconds == null) return '';
  final d = DateTime.now().millisecondsSinceEpoch / 1000 - epochSeconds;
  if (d < 60) return 'just now';
  if (d < 3600) return '${d ~/ 60}m ago';
  if (d < 86400) return '${d ~/ 3600}h ago';
  if (d < 86400 * 30) return '${d ~/ 86400}d ago';
  final date = DateTime.fromMillisecondsSinceEpoch((epochSeconds * 1000).round());
  return '${_months[date.month - 1].substring(0, 3)} ${date.year}';
}
