import 'package:flutter_riverpod/flutter_riverpod.dart';

class RollLogEntry {
  final String message;
  final DateTime timestamp;

  const RollLogEntry({
    required this.message,
    required this.timestamp,
  });

  String get formattedTime =>
      '${timestamp.hour.toString().padLeft(2, '0')}:'
      '${timestamp.minute.toString().padLeft(2, '0')}:'
      '${timestamp.second.toString().padLeft(2, '0')}';

  String get formattedDateTime =>
      '${timestamp.day.toString().padLeft(2, '0')}/'
      '${timestamp.month.toString().padLeft(2, '0')}/'
      '${timestamp.year} $formattedTime';
}

class RollLogNotifier extends Notifier<List<RollLogEntry>> {
  static const int _maxEntries = 50;

  @override
  List<RollLogEntry> build() => const [];

  void add(String message) {
    final entry = RollLogEntry(
      message: message,
      timestamp: DateTime.now(),
    );
    final updated = [entry, ...state];
    state = updated.length > _maxEntries
        ? updated.sublist(0, _maxEntries)
        : updated;
  }

  void clear() => state = const [];

  /// Formats the session roll history in chronological order as plain text.
  String exportAsText({String? characterName, bool isEn = false}) {
    final buffer = StringBuffer();
    buffer.writeln(
      isEn ? 'AD&D 2e — Session Roll History' : 'AD&D 2e — Histórico de Rolagens',
    );
    if (characterName != null && characterName.trim().isNotEmpty) {
      buffer.writeln(
        '${isEn ? 'Character' : 'Personagem'}: ${characterName.trim()}',
      );
    }
    buffer.writeln(
      '${isEn ? 'Exported at' : 'Exportado em'}: '
      '${RollLogEntry(message: '', timestamp: DateTime.now()).formattedDateTime}',
    );
    buffer.writeln('-' * 40);

    for (final entry in state.reversed) {
      buffer.writeln('[${entry.formattedTime}] ${entry.message}');
    }

    return buffer.toString();
  }
}

final rollLogProvider = NotifierProvider<RollLogNotifier, List<RollLogEntry>>(
  RollLogNotifier.new,
);