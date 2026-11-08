import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов состояния
import '../../repositories/benchmark_repository.dart';   // Модель результатов бенчмарка

// Состояние экрана нагрузочного тестирования производительности
class BenchmarkState extends Equatable {                 // Неизменяемое состояние экрана бенчмарка
  final bool isSeeding;                                  // Флаг генерации 10 000 задач
  final bool isRunningBenchmark;                         // Флаг выполнения замера скорости
  final String statusMessage;                            // Текущее сообщение о ходе операции
  final double progress;                                 // Прогресс генерации от 0.0 до 1.0
  final BenchmarkResult? result;                         // Результаты сравнительного замера времени
  final String? errorMessage;                            // Описание ошибки

  const BenchmarkState({                                 // Конструктор состояния
    this.isSeeding = false,                              // По умолчанию не генерирует
    this.isRunningBenchmark = false,                     // По умолчанию тест не запущен
    this.statusMessage = 'Готов к запуску тестов',       // Начальный статус
    this.progress = 0.0,                                 // Нулевой прогресс
    this.result,                                         // Результат отсутствует
    this.errorMessage,                                   // Ошибка отсутствует
  });                                                    // Завершение конструктора

  // Копирование состояния с изменением свойств
  BenchmarkState copyWith({                              // Метод copyWith
    bool? isSeeding,                                     // Флаг генерации
    bool? isRunningBenchmark,                            // Флаг замера
    String? statusMessage,                               // Статус
    double? progress,                                    // Прогресс
    BenchmarkResult? result,                             // Результат
    String? errorMessage,                                // Ошибка
    bool clearError = false,                             // Сброс ошибки
  }) {                                                   // Тело copyWith
    return BenchmarkState(                               // Создание нового объекта
      isSeeding: isSeeding ?? this.isSeeding,            // Сохранение или обновление флага генерации
      isRunningBenchmark:                                // Сохранение или обновление флага замера
          isRunningBenchmark ?? this.isRunningBenchmark, // Значение флага замера
      statusMessage: statusMessage ?? this.statusMessage,// Статус
      progress: progress ?? this.progress,               // Прогресс
      result: result ?? this.result,                     // Результат
      errorMessage:                                      // Ошибка
          clearError ? null : (errorMessage ?? this.errorMessage), // Сброс ошибки
    );                                                   // Завершение создания
  }                                                      // Завершение copyWith

  @override                                              // Свойства для сравнения
  List<Object?> get props => [                           // Список полей
        isSeeding,                                       // Генерация
        isRunningBenchmark,                              // Замер
        statusMessage,                                   // Статус
        progress,                                        // Прогресс
        result,                                          // Результат
        errorMessage,                                    // Ошибка
      ];                                                 // Завершение props
}                                                        // Конец класса BenchmarkState

