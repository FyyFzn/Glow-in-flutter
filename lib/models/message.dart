class GlowinMessage {
  const GlowinMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.message,
    required this.createdAt,
  });

  final int id;
  final int senderId;
  final int receiverId;
  final String message;
  final String? createdAt;

  factory GlowinMessage.fromJson(Map<String, dynamic> json) {
    return GlowinMessage(
      id: _asInt(json['id']),
      senderId: _asInt(json['sender_id']),
      receiverId: _asInt(json['receiver_id']),
      message: json['message']?.toString() ?? '',
      createdAt: json['created_at']?.toString(),
    );
  }
}

int _asInt(Object? value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}