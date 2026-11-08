import 'package:flutter_bloc/flutter_bloc.dart';            // Библиотека Flutter BLoC
import '../../repositories/benchmark_repository.dart';   // Репозиторий нагрузочного тестирования
import 'benchmark_event.dart';                           // Входящие события бенчмарка
import 'benchmark_state.dart';                           // Состояния бенчмарка

// BLoC нагрузочного тестирования: пакетная генерация 10k задач и замер скорости индексов (п. 4.4)
class BenchmarkBloc extends Bloc<BenchmarkEvent, BenchmarkState> { // Класс логики бенчмаркинга
  final BenchmarkRepository benchmarkRepository;         // Внедренный репозиторий нагрузочного тестирования

  BenchmarkBloc({required this.benchmarkRepository})     // Конструктор BLoC
      : super(const BenchmarkState()) {                 // Начальное состояние
    on<SeedBenchmarkDatasetEvent>(_onSeedDataset);       // Регистрация генерации
    on<RunBenchmarkComparisonEvent>(_onRunComparison);   // Регистрация замера скорости
  }                                                      // Завершение конструктора

  // Обработчик пакетной генерации 1000 пользователей, 100 проектов и 10000 задач
  Future<void> _onSeedDataset(                           // Генерация тестовой базы
    SeedBenchmarkDatasetEvent event,                     // Событие
    Emitter<BenchmarkState> emit,                        // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(                                 // Установка состояния генерации
      isSeeding: true,                                   // Запуск процесса
      statusMessage: 'Подготовка к пакетной генерации данных...', // Статус
      progress: 0.05,                                    // Начальный прогресс
      clearError: true,                                  // Сброс ошибок
    ));                                                  // Завершение copyWith

    try {                                                // Пакетная вставка в транзакции
      await benchmarkRepository.seedLargeDataset(        // Вызов пакетного генератора
        onProgress: (message, progressVal) {             // Обработка прогресса
          emit(state.copyWith(                           // Обновление шкалы в UI
            statusMessage: message,                      // Текущее сообщение
            progress: progressVal,                       // Значение прогресса
          ));                                            // Завершение copyWith
        },                                               // Завершение коллбэка
      );                                                 // Завершение seedLargeDataset

      emit(state.copyWith(                               // Завершение генерации
        isSeeding: false,                                // Сброс флага генерации
        statusMessage: '10 000 задач, 100 проектов и 1 000 пользователей загружены!', // Статус успеха
        progress: 1.0,                                   // 100%
      ));                                                // Завершение copyWith
    } catch (e) {                                        // Обработка сбоя
      emit(state.copyWith(                               // Эмит ошибки
        isSeeding: false,                                // Сброс флага
        statusMessage: 'Сбой генерации данных',          // Статус ошибки
        errorMessage: 'Ошибка при вставке данных: $e',   // Текст ошибки
      ));                                                // Завершение copyWith
    }                                                    // Завершение catch
  }                                                      // Конец _onSeedDataset

  // Обработчик сравнительного тестирования производительности с/без индексов
  Future<void> _onRunComparison(                         // Запуск сравнительного теста
    RunBenchmarkComparisonEvent event,                   // Событие
    Emitter<BenchmarkState> emit,                        // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(                                 // Установка состояния тестирования
      isRunningBenchmark: true,                          // Запуск бенчмарка
      statusMessage: 'Выполняются замеры SQL-запросов с индексами и без них...', // Статус
      clearError: true,                                  // Очистка ошибок
    ));                                                  // Завершение copyWith

    try {                                                // Запуск замеров
      final result = await benchmarkRepository.runBenchmarkComparison(); // Выполнение теста
      emit(state.copyWith(                               // Эмитим результаты
        isRunningBenchmark: false,                       // Сброс флага теста
        statusMessage: 'Тестирование производительности успешно завершено!', // Статус
        result: result,                                  // Сравнительные результаты замеров
      ));                                                // Завершение copyWith
    } catch (e) {                                        // Обработка сбоя
      emit(state.copyWith(                               // Эмит ошибки
        isRunningBenchmark: false,                       // Сброс флага
        statusMessage: 'Сбой тестирования скорости',     // Статус
        errorMessage: 'Ошибка бенчмарка: $e',            // Текст ошибки
      ));                                                // Завершение copyWith
    }                                                    // Завершение catch
  }                                                      // Конец _onRunComparison
}                                                        // Конец класса BenchmarkBloc

