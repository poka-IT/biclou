/// A message to customer service, `POST /accounts/{id}/mail` (docs/api.md §5.12).
library;

import 'dart:typed_data';

/// `complaintType` of a support message.
enum ComplaintType {
  subscription('SUBSCRIPTION'),
  payment('PAYMENT'),
  trip('TRIP'),
  parking('PARKING');

  const ComplaintType(this.api);

  final String api;
}

/// A file joined to a support message (one `attachments` part each).
final class SupportAttachment {
  const SupportAttachment({
    required this.filename,
    required this.bytes,
    this.contentType = 'application/octet-stream',
  });

  final String filename;
  final Uint8List bytes;

  /// `application/pdf`, `image/jpeg`...
  final String contentType;
}

/// The multipart form of "J'ai besoin d'aide" (docs/api.md §5.12). Never
/// captured: the fields are those of the official app's interface, and the
/// format of [date] and [amount] is not documented (sent here as an API
/// timestamp and as cents).
final class SupportMessage {
  const SupportMessage({
    required this.complaintType,
    required this.message,
    this.subscriptionId,
    this.tripId,
    this.transactionId,
    this.date,
    this.amount,
    this.status,
    this.attachments = const [],
  });

  final ComplaintType complaintType;
  final String message;
  final String? subscriptionId;
  final String? tripId;
  final String? transactionId;
  final DateTime? date;
  final int? amount;
  final String? status;
  final List<SupportAttachment> attachments;
}
