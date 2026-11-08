import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов состояния
import '../../models/task_with_details.dart';            // Обогащенная модель задачи

// Состояние экрана корзины удаленных задач (Soft Delete)
class TrashState extends Equatable {                     // Неизменяемое состояние корзины
  final List<TaskWithDetails> deletedTasks;              // Список удаленных задач из SQLite (deleted_at IS NOT NULL)
  final bool isLoading;                                  // Флаг загрузки
  final String? errorMessage;                            // Описание ошибки
  final String? successMessage;                          // Сообщение об успехе операции

  const TrashState({                                     // Конструктор состояния
    this.deletedTasks = const [],                        // По умолчанию пустой список
    this.isLoading = false,                              // Загрузка
    this.errorMessage,                                   // Ошибка
    this.successMessage,                                 // Успех
  });                                                    // Завершение конструктора

  // Копирование состояния с изменением свойств
  TrashState copyWith({                                  // Метод copyWith
    List<TaskWithDetails>? deletedTasks,                 // Новый список удаленных задач
    bool? isLoading,                                     // Флаг загрузки
    String? errorMessage,                                // Ошибка
    bool clearError = false,                             // Сброс ошибки
    String? successMessage,                              // Успех
    bool clearSuccess = false,                           // Сброс успеха
  }) {                                                   // Тело copyWith
    return TrashState(                                   // Создание объекта состояния
      deletedTasks: deletedTasks ?? this.deletedTasks,   // Сохраняем или обновляем задачи
      isLoading: isLoading ?? this.isLoading,            // Обновляем флаг
      errorMessage:                                      // Обновляем ошибку
          clearError ? null : (errorMessage ?? this.errorMessage), // Сброс или сохранение
      successMessage:                                    // Обновляем успех
          clearSuccess ? null : (successMessage ?? this.successMessage), // Сброс или сохранение
    );                                                   // Завершение создания
  }                                                      // Завершение copyWith

  @override                                              // Свойства для сравнения
  List<Object?> get props => [deletedTasks, isLoading, errorMessage, successMessage]; // Список полей
}                                                        // Конец класса TrashState

