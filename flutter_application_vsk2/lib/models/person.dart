/// Mixin (примесь) для добавления возможности логирования действий
/// к разным классам без создания сложной иерархии наследования.
mixin ActivityLogger {
  final List<String> _logs = [];

  List<String> get logs => List.unmodifiable(_logs);

  void logAction(String action) {
    final String time = DateTime.now().toIso8601String().substring(11, 19);
    _logs.add('[$time] $action');
  }
}

/// Базовый класс человека.
/// Демонстрирует инкапсуляцию (приватные поля _name, _email и геттеры/сеттеры),
/// конструктор и переопределение toString().
class Person {
  String _name;
  String _email;

  Person(this._name, this._email);

  // Геттеры для чтения приватных полей
  String get name => _name;
  String get email => _email;

  // Сеттеры с простой проверкой (инкапсуляция)
  set name(String value) {
    if (value.trim().isNotEmpty) {
      _name = value.trim();
    }
  }

  set email(String value) {
    if (value.contains('@')) {
      _email = value.trim();
    }
  }

  /// Метод описания человека, который переопределяется в наследниках.
  String getRoleDescription() {
    return 'Участник кампуса: $_name ($_email)';
  }

  @override
  String toString() {
    return 'Person(name: $_name, email: $_email)';
  }
}

/// Класс студента, наследуется от Person и подключает mixin ActivityLogger.
class Student extends Person with ActivityLogger {
  final String studyProgram;
  final int course;

  Student({
    required String name,
    required String email,
    this.studyProgram = 'Прикладная информатика',
    this.course = 1,
  }) : super(name, email);

  @override
  String getRoleDescription() {
    return 'Студент: $name • $studyProgram ($course курс)';
  }

  @override
  String toString() {
    return 'Student(name: $name, email: $email, program: $studyProgram, course: $course)';
  }
}

/// Класс организатора мероприятия, наследуется от Person и использует ActivityLogger.
class Organizer extends Person with ActivityLogger {
  final String department;

  Organizer({
    required String name,
    required String email,
    required this.department,
  }) : super(name, email);

  @override
  String getRoleDescription() {
    return 'Организатор: $name • $department';
  }

  @override
  String toString() {
    return 'Organizer(name: $name, email: $email, department: $department)';
  }
}
