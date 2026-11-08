import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов состояния
import '../../models/task_filter.dart';                  // Модель параметров фильтрации и пагинации
import '../../models/task_with_details.dart';            // Модель задачи с контекстом проекта и исполнителя

// Состояние каталога задач
class TasksState extends Equatable {                     // Неизменяемое состояние BLoC задач
  final List<TaskWithDetails> tasks;                     // Список отображаемых задач текущей страницы
  final TaskFilter filter;                               // Текущие активные фильтры, сортировка и пагинация
  final bool isLoading;                                  // Флаг фоновой загрузки или обновления
  final String? errorMessage;                            // Сообщение об ошибке (например, лимит 3 задач)
  final String? successMessage;                          // Сообщение об успешном выполнении действия

  const TasksState({                                     // Конструктор состояния
    this.tasks = const [],                               // Пустой список по умолчанию
    this.filter = const TaskFilter(),                    // Фильтр по умолчанию
    this.isLoading = false,                              // Загрузка
    this.errorMessage,                                   // Ошибка
    this.successMessage,                                 // Успех
  });                                                    // Завершение конструктора

  // Метод создания нового состояния с частичным обновлением
  TasksState copyWith({                                  // Метод copyWith
    List<TaskWithDetails>? tasks,                        // Новый список задач
    TaskFilter? filter,                                  // Новый фильтр
    bool? isLoading,                                     // Новый флаг загрузки
    String? errorMessage,                                // Новая ошибка
    bool clearError = false,                             // Сброс ошибки
    String? successMessage,                              // Новое сообщение успеха
    bool clearSuccess = false,                           // Сброс успеха
  }) {                                                   // Тело copyWith
    return TasksState(                                   // Создание нового объекта состояния
      tasks: tasks ?? this.tasks,                        // Задачи
      filter: filter ?? this.filter,                     // Фильтр
      isLoading: isLoading ?? this.isLoading,            // Загрузка
      errorMessage:                                      // Ошибка
          clearError ? null : (errorMessage ?? this.errorMessage), // Сброс или сохранение
      successMessage:                                    // Успех
          clearSuccess ? null : (successMessage ?? this.successMessage), // Сброс или сохранение
    );                                                   // Завершение создания
  }                                                      // Завершение copyWith

  // Текущий номер страницы пагинации (начиная с 1)
  int get currentPage => (filter.offset / filter.limit).floor() + 1; // Вычисление номера страницы

  @override                                              // Свойства для сравнения состояний
  List<Object?> get props => [                           // Список полей
        tasks,                                           // Задачи
        filter,                                          // Фильтр
        isLoading,                                       // Загрузка
        errorMessage,                                    // Ошибка
        successMessage,                                  // Успех
      ];                                                 // Завершение props
}                                                        // Конец класса TasksState

