import 'package:equatable/equatable.dart';              // Базовый класс для сравнения событий BLoC

// Базовый класс событий экрана нагрузочного тестирования и бенчмаркинга
abstract class BenchmarkEvent extends Equatable {        // Корневой класс событий бенчмарка
  const BenchmarkEvent();                                // Конструктор

  @override                                              // Свойства
  List<Object?> get props => [];                         // Пустой список
}                                                        // Конец BenchmarkEvent

// Событие запуска генерации большого объема данных (1000 пользователей, 100 проектов, 10000 задач)
class SeedBenchmarkDatasetEvent extends BenchmarkEvent { // Запуск вставки данных
  const SeedBenchmarkDatasetEvent();                     // Конструктор
}                                                        // Конец SeedBenchmarkDatasetEvent

// Событие запуска сравнительного теста производительности SQL-запросов (с индексами и без них)
class RunBenchmarkComparisonEvent extends BenchmarkEvent { // Запуск замера времени
  const RunBenchmarkComparisonEvent();                   // Конструктор
}                                                        // Конец RunBenchmarkComparisonEvent

