import 'person.dart';

/// Модель университетского мероприятия.
/// Содержит базовые типы данных (String, int, double, bool),
/// инкапсулированное поле _maxSeats, mixin ActivityLogger и toString().
class Event with ActivityLogger {
  final String id;
  final String title;
  final String description;
  final String category;
  final DateTime date;
  final String location;
  final double rating;
  final bool isOnlineAvailable;
  final Organizer organizer;

  // Приватное поле максимального количества мест (инкапсуляция)
  int _maxSeats;

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.date,
    required this.location,
    required int maxSeats,
    required this.organizer,
    this.rating = 4.8,
    this.isOnlineAvailable = true,
  }) : _maxSeats = maxSeats > 0 ? maxSeats : 1;

  int get maxSeats => _maxSeats;

  set maxSeats(int value) {
    if (value > 0) {
      _maxSeats = value;
      logAction('Обновлён лимит мест для "$title": $_maxSeats');
    }
  }

  /// Удобное форматирование даты в строку вида ДД.ММ.ГГГГ ЧЧ:ММ
  String get formattedDate {
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String hour = date.hour.toString().padLeft(2, '0');
    final String minute = date.minute.toString().padLeft(2, '0');
    return '$day.$month.${date.year} в $hour:$minute';
  }

  @override
  String toString() {
    return 'Event(id: $id, title: $title, category: $category, seats: $_maxSeats)';
  }
}
