import 'dart:async';
import '../models/event.dart';

/// Вспомогательные функции и учебные примеры по основам языка Dart.

// ==================== 1. ФУНКЦИИ С РАЗНЫМИ ТИПАМИ ПАРАМЕТРОВ ====================

/// Обязательный позиционный параметр + необязательный позиционный со значением по умолчанию.
String formatEventHeader(String title, [String prefix = 'Мероприятие']) {
  return '$prefix: $title';
}

/// Именованные параметры (обязательный required и со значением по умолчанию).
String buildWelcomeMessage({
  required String studentName,
  String university = 'СмолГУ',
  bool showEmoji = true,
}) {
  final String icon = showEmoji ? '🎓 ' : '';
  return '$iconДобро пожаловать в Campus Events ($university), $studentName!';
}

// ==================== 2. КЛАССИЧЕСКИЕ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ====================

/// Проверка, является ли число простым (используются if/else и цикл for).
bool isPrime(int number) {
  if (number < 2) {
    return false;
  }
  for (int i = 2; i * i <= number; i++) {
    if (number % i == 0) {
      return false;
    }
  }
  return true;
}

/// Вычисление факториала числа (используются if/else и цикл while).
int factorial(int n) {
  if (n < 0) {
    return 0;
  }
  int result = 1;
  int current = 2;
  while (current <= n) {
    result *= current;
    current++;
  }
  return result;
}

/// Поиск максимального числа в списке (используются if/else и цикл for).
int findMax(List<int> numbers) {
  if (numbers.isEmpty) {
    return 0;
  }
  int maxVal = numbers[0];
  for (int i = 1; i < numbers.length; i++) {
    if (numbers[i] > maxVal) {
      maxVal = numbers[i];
    }
  }
  return maxVal;
}

/// Проверка, является ли год високосным (конструкция if / else).
bool isLeapYear(int year) {
  if (year % 400 == 0) {
    return true;
  } else if (year % 100 == 0) {
    return false;
  } else if (year % 4 == 0) {
    return true;
  } else {
    return false;
  }
}

// ==================== 3. ФУНКЦИОНАЛЬНОЕ ПРОГРАММИРОВАНИЕ ====================

/// Функция, принимающая другую функцию в качестве аргумента (предикат фильтрации).
List<Event> filterEventsByRule(
  List<Event> events,
  bool Function(Event event) rule,
) {
  return events.where(rule).toList();
}

/// Пример обработки списка чисел функцией высшего порядка, map(), where(), fold().
Map<String, dynamic> runFunctionalListExample() {
  final List<int> seatsPerRoom = [12, 5, 24, 8, 30, 3];

  // where(): оставляем только залы, где не меньше 10 мест
  final List<int> largeRooms = seatsPerRoom.where((seats) => seats >= 10).toList();

  // map(): превращаем числа в понятные текстовые строки
  final List<String> roomLabels =
      largeRooms.map((seats) => '$seats мест').toList();

  // fold(): складываем все места, чтобы узнать общую вместимость
  final int totalSeats =
      seatsPerRoom.fold(0, (int sum, int item) => sum + item);

  return {
    'source': seatsPerRoom,
    'largeRooms': largeRooms,
    'roomLabels': roomLabels,
    'totalSeats': totalSeats,
  };
}

/// Демонстрация объявления и изменения базовых типов данных Dart.
String runVariablesDemo() {
  String campusName = 'СмолГУ';
  int eventsCount = 5;
  double averageRating = 4.7;
  bool isRegistrationOpen = true;

  // Изменяем значения переменных
  campusName = '$campusName (Кампус)';
  eventsCount += 1;
  averageRating = (averageRating + 5.0) / 2;
  isRegistrationOpen = !isRegistrationOpen;
  isRegistrationOpen = true;

  return 'String: $campusName | int: $eventsCount | '
      'double: ${averageRating.toStringAsFixed(2)} | bool: $isRegistrationOpen';
}

// ==================== 4. EVENT LOOP, MICROTASK QUEUE И EVENT QUEUE ====================

/// Наглядный пример порядка выполнения задач в Dart EventLoop:
/// 1) Сначала выполняется весь синхронный код.
/// 2) Затем полностью опустошается Microtask Queue (scheduleMicrotask / Future.microtask).
/// 3) Затем Event Loop берёт задачи из Event Queue (Future / Future.delayed).
Future<List<String>> runEventLoopDemo() async {
  final List<String> executionLog = [];
  final Completer<void> done = Completer<void>();

  executionLog.add('1. Синхронный код: старт функции');

  // Задача попадает в Event Queue
  Future(() {
    executionLog.add('4. Event Queue: обычный Future()');
  });

  // Задача с задержкой также попадает в Event Queue после таймера
  Future.delayed(const Duration(milliseconds: 50), () {
    executionLog.add('5. Event Queue: Future.delayed(50ms)');
    if (!done.isCompleted) {
      done.complete();
    }
  });

  // Задача попадает в Microtask Queue — выполнится раньше Event Queue!
  scheduleMicrotask(() {
    executionLog.add('3. Microtask Queue: scheduleMicrotask()');
  });

  executionLog.add('2. Синхронный код: конец функции');

  await done.future;
  return executionLog;
}
