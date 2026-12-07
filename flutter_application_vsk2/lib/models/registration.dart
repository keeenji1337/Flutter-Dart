import 'event.dart';
import 'person.dart';

/// Модель регистрации студента на мероприятие.
class Registration {
  final String id;
  final Event event;
  final Student student;
  final int age;
  final String participationFormat; // 'Очно' или 'Онлайн'
  final bool agreedToRules;
  final bool wantsNotifications;
  final String preferences;
  final DateTime createdAt;

  Registration({
    required this.id,
    required this.event,
    required this.student,
    required this.age,
    required this.participationFormat,
    required this.agreedToRules,
    required this.wantsNotifications,
    required this.preferences,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  @override
  String toString() {
    return 'Registration(event: ${event.title}, student: ${student.name}, '
        'format: $participationFormat, age: $age)';
  }
}
