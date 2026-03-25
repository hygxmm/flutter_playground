class ConversationItem {
  const ConversationItem({
    required this.title,
    required this.lastMessage,
    required this.time,
  });

  final String title;
  final String lastMessage;
  final String time;

  factory ConversationItem.fromJson(Map<String, dynamic> json) {
    return ConversationItem(
      title: _readRequiredString(json, 'title'),
      lastMessage: _readRequiredString(json, 'lastMsg'),
      time: _readRequiredString(json, 'time'),
    );
  }

  static String _readRequiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String) {
      return value;
    }

    throw FormatException('ConversationItem 字段 "$key" 缺失或不是字符串。');
  }
}
