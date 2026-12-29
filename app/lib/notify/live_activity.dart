// The live activity (native: android/.../notify/LiveActivity.kt): one ongoing
// notification Android 16 promotes to a Live Update — the status bar chip, the
// top of the shade, the lock screen.
//
// The activity is fed from the app's task state; with the pet overlay gone
// there is nothing here to derive it from yet, so the type stays for the
// notification channel while no activity is published.

import 'package:flutter/foundation.dart';

enum LiveKind { running, waiting, done, failed }

/// What the live activity says. Equal values are not pushed again.
@immutable
class LiveActivity {
  const LiveActivity({
    required this.kind,
    required this.title,
    required this.text,
    required this.chip,
    required this.publicText,
    this.since,
    this.eventId,
    this.focusChip,
    this.requestId,
    this.approveLabel,
    this.declineLabel,
    this.hasActiveRuns,
    this.badgeCount,
  });

  final LiveKind kind;

  /// The conversation's title, masked.
  final String title;
  final String text;

  /// A word or two for the chip and the island.
  final String chip;

  /// Ultra-short 2–5 char label for HyperOS Super Island bigIslandArea.
  final String? focusChip;

  /// The lock screen's line when it hides sensitive content.
  final String publicText;

  /// When the run started: the chip counts up from it.
  final DateTime? since;

  /// The request it waits on (real host eventId only; never synthetic).
  final String? eventId;

  /// Pending approval request ID when inline Allow/Deny actions are safe to offer.
  final String? requestId;
  final String? approveLabel;
  final String? declineLabel;

  /// True whenever ANY session is still running across connected hosts.
  final bool? hasActiveRuns;

  /// Extra concurrent active runs or pending items beyond the primary one (0 when single).
  final int? badgeCount;

  Map<String, Object?> toMap() => {
    'kind': kind.name,
    'title': title,
    'text': text,
    'chip': chip,
    'publicText': publicText,
    'sinceMs': ?since?.millisecondsSinceEpoch,
    'eventId': ?eventId,
    'focusChip': ?focusChip,
    'requestId': ?requestId,
    'approveLabel': ?approveLabel,
    'declineLabel': ?declineLabel,
    'hasActiveRuns': ?hasActiveRuns,
    'badgeCount': ?badgeCount,
  };

  @override
  bool operator ==(Object other) =>
      other is LiveActivity &&
      other.kind == kind &&
      other.title == title &&
      other.text == text &&
      other.chip == chip &&
      other.focusChip == focusChip &&
      other.publicText == publicText &&
      other.since == since &&
      other.eventId == eventId &&
      other.requestId == requestId &&
      other.approveLabel == approveLabel &&
      other.declineLabel == declineLabel &&
      other.hasActiveRuns == hasActiveRuns &&
      other.badgeCount == badgeCount;

  @override
  int get hashCode => Object.hash(
    kind,
    title,
    text,
    chip,
    focusChip,
    publicText,
    since,
    eventId,
    requestId,
    approveLabel,
    declineLabel,
    hasActiveRuns,
    badgeCount,
  );

  @override
  String toString() => 'LiveActivity(${kind.name} "$title" · $text)';
}
