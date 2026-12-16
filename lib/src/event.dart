import 'errors.dart' show ErrorInfo;

/// "high" for failures that need action, "low" for noisy info.
enum Priority { low, normal, high }

/// What a card means, shown as its color: success green, warning amber, error red, info blue.
/// Separate from [Priority], which sets how loud the push is.
enum CardStatus { success, warning, error, info }

/// How a button looks: "danger" renders red, "primary" filled.
enum ActionStyle { normal, primary, danger }

/// A button on the card. Tapping it POSTs a signed request to your action URL.
class BeepoAction {
  /// Stable id your handler switches on, e.g. "refund". ≤ 64 chars.
  final String id;

  /// Button text. ≤ 40 chars.
  final String label;

  /// Sent back to your handler when the button is tapped, e.g. {'order': 1042}. ≤ 4 KB.
  final Map<String, Object?>? payload;

  /// Ask "Run <label>?" before sending. Use for anything destructive.
  final bool confirm;

  final ActionStyle style;

  /// Override where this button POSTs. Defaults to the source's action URL. https only.
  final String? url;

  const BeepoAction({
    required this.id,
    required this.label,
    this.payload,
    this.confirm = false,
    this.style = ActionStyle.normal,
    this.url,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'label': label,
        if (payload != null) 'payload': payload,
        if (confirm) 'confirm': true,
        if (style != ActionStyle.normal) 'style': style.name,
        if (url != null) 'url': url,
      };
}

/// One notification. Only [title] is required.
class BeepoEvent {
  /// Push title: what happened, in plain words. ≤ 120 chars.
  final String title;

  /// Dotted, stable name used for muting and counters, e.g. "user.signup". ≤ 64 chars.
  /// The server defaults it to "notification".
  final String? event;

  /// Body text, markdown subset. ≤ 4 KB.
  final String? message;

  final Priority? priority;

  /// The card's color and chip, e.g. [CardStatus.success] for a resolved incident. A success without a
  /// priority arrives quietly; sent with the same [group] as an alert, the group shows as resolved and
  /// its repeat pushes stop.
  final CardStatus? status;

  /// Routes the event by subject, e.g. "payments", "signups". Lowercase letters, digits, - _ and dots, ≤ 64 chars.
  final String? topic;

  /// Stable key that groups related events into one card, e.g. "order-1042". ≤ 128 chars.
  final String? group;

  /// Key/value fields shown on the card. ≤ 16 KB as JSON. Never put secrets here.
  final Map<String, Object?>? data;

  /// Up to 3 buttons.
  final List<BeepoAction>? actions;

  /// https link opened by the card's "Open" button.
  final String? url;

  /// https image shown on the card.
  final String? image;

  /// Defaults to when Beepo receives it.
  final DateTime? timestamp;

  /// "production", "staging"… Defaults to the client's environment. ≤ 32 chars.
  final String? environment;

  /// Version or commit, e.g. "1.4.2+31". Defaults to the client's release. ≤ 32 chars.
  final String? release;

  /// Set by sendError().
  final ErrorInfo? error;

  /// Your own key for this event, like "order-1042" (1 to 128 chars). Beepo posts an event with a given
  /// key once per source: a repeat comes back `ok` with [SendResult.duplicate] and the first event's id.
  /// Keys are remembered for 30 days. Without it, each send() gets a fresh key that only covers its retries.
  final String? dedupeKey;

  const BeepoEvent(
    this.title, {
    this.event,
    this.message,
    this.priority,
    this.status,
    this.topic,
    this.group,
    this.data,
    this.actions,
    this.url,
    this.image,
    this.timestamp,
    this.environment,
    this.release,
    this.error,
    this.dedupeKey,
  });

  /// A copy with the given fields replaced.
  BeepoEvent copyWith({
    String? title,
    String? event,
    String? message,
    Priority? priority,
    CardStatus? status,
    String? topic,
    String? group,
    Map<String, Object?>? data,
    List<BeepoAction>? actions,
    String? url,
    String? image,
    DateTime? timestamp,
    String? environment,
    String? release,
    ErrorInfo? error,
    String? dedupeKey,
  }) =>
      BeepoEvent(
        title ?? this.title,
        event: event ?? this.event,
        message: message ?? this.message,
        priority: priority ?? this.priority,
        status: status ?? this.status,
        topic: topic ?? this.topic,
        group: group ?? this.group,
        data: data ?? this.data,
        actions: actions ?? this.actions,
        url: url ?? this.url,
        image: image ?? this.image,
        timestamp: timestamp ?? this.timestamp,
        environment: environment ?? this.environment,
        release: release ?? this.release,
        error: error ?? this.error,
        dedupeKey: dedupeKey ?? this.dedupeKey,
      );

  /// The JSON body POSTed to /v1/events.
  Map<String, Object?> toJson() => {
        if (event != null) 'event': event,
        'title': title,
        if (message != null) 'message': message,
        if (priority != null) 'priority': priority!.name,
        if (status != null) 'status': status!.name,
        if (topic != null) 'topic': topic,
        if (group != null) 'group': group,
        if (data != null) 'data': data,
        if (actions != null) 'actions': actions!.map((a) => a.toJson()).toList(),
        if (url != null) 'url': url,
        if (image != null) 'image': image,
        if (timestamp != null) 'timestamp': timestamp!.toUtc().toIso8601String(),
        if (environment != null) 'environment': environment,
        if (release != null) 'release': release,
        if (error != null) 'error': error!.toJson(),
      };
}

/// What send() returns. Check [ok]; send() never throws.
class SendResult {
  final bool ok;
  final String? id;

  /// The source's chat.
  final String? chatId;

  /// Every chat the event shows in.
  final List<String>? chatIds;
  final String? topic;
  final String? groupId;
  final int? status;
  final String? error;

  /// sendError() only: the error's fingerprint.
  final String? fingerprint;

  /// sendError() only: why nothing was sent ("development", "repeat", "loop").
  final String? skipped;

  /// True when an event with the same [BeepoEvent.dedupeKey] was already posted: nothing new was made,
  /// [id] is the first one's.
  final bool duplicate;

  /// What Beepo took off the event before storing it, as `{field, message}`. Only with a publishable key,
  /// which can't send action buttons, url, image or high priority: the event still arrives without them.
  final List<({String field, String message})>? warnings;

  const SendResult({
    required this.ok,
    this.id,
    this.chatId,
    this.chatIds,
    this.topic,
    this.groupId,
    this.status,
    this.error,
    this.fingerprint,
    this.skipped,
    this.warnings,
    this.duplicate = false,
  });

  SendResult _with({String? fingerprint, String? skipped}) => SendResult(
        ok: ok,
        id: id,
        chatId: chatId,
        chatIds: chatIds,
        topic: topic,
        groupId: groupId,
        status: status,
        error: error,
        fingerprint: fingerprint ?? this.fingerprint,
        skipped: skipped ?? this.skipped,
        warnings: warnings,
        duplicate: duplicate,
      );

  @override
  String toString() => ok ? 'SendResult(ok, id: $id)' : 'SendResult(failed, $status: $error)';
}

/// Internal: lets the client add a fingerprint to a result.
SendResult withFingerprint(SendResult r, String fp) => r._with(fingerprint: fp);

/// A failure from send(), sendError() or setChat(), passed to `onError`.
class BeepoException implements Exception {
  final String message;
  final int? status;
  final Object? details;
  BeepoException(this.message, [this.status, this.details]);
  @override
  String toString() => 'BeepoException: $message';
}

/// The chat's preset line icons. Any single emoji or an https:// picture URL works too.
abstract final class ChatIcon {
  static const cart = 'cart', card = 'card', user = 'user', rocket = 'rocket', alert = 'alert', box = 'box';
  static const mail = 'mail', chart = 'chart', bell = 'bell', code = 'code', calendar = 'calendar', heart = 'heart';
}
