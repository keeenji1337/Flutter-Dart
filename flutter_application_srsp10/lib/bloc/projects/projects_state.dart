import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов состояния
import '../../database/app_database.dart';               // Сущности Drift базы данных

// Состояние каталога проектов
class ProjectsState extends Equatable {                  // Состояние BLoC проектов
  final List<ProjectEntry> projects;                     // Список проектов из базы данных SQLite
  final bool isLoading;                                  // Флаг фоновой загрузки или выполнения операции
  final String? errorMessage;                            // Описание ошибки при сбое
  final String? successMessage;                          // Сообщение об успешном выполнении

  const ProjectsState({                                  // Конструктор состояния
    this.projects = const [],                            // По умолчанию пустой список
    this.isLoading = false,                              // Флаг загрузки
    this.errorMessage,                                   // Текст ошибки
    this.successMessage,                                 // Текст успеха
  });                                                    // Завершение конструктора

  // Создание нового состояния с частичной заменой свойств
  ProjectsState copyWith({                               // Метод copyWith для иммутабельного обновления
    List<ProjectEntry>? projects,                        // Новый список проектов
    bool? isLoading,                                     // Новый флаг загрузки
    String? errorMessage,                                // Новая ошибка
    bool clearError = false,                             // Сброс ошибки
    String? successMessage,                              // Новое сообщение успеха
    bool clearSuccess = false,                           // Сброс успеха
  }) {                                                   // Тело copyWith
    return ProjectsState(                                // Возврат нового экземпляра состояния
      projects: projects ?? this.projects,               // Обновление или сохранение проектов
      isLoading: isLoading ?? this.isLoading,            // Обновление индикатора загрузки
      errorMessage:                                      // Обновление ошибки
          clearError ? null : (errorMessage ?? this.errorMessage), // Сброс или сохранение
      successMessage:                                    // Обновление сообщения успеха
          clearSuccess ? null : (successMessage ?? this.successMessage), // Сброс или сохранение
    );                                                   // Завершение создания
  }                                                      // Завершение copyWith

  @override                                              // Свойства для сравнения состояний
  List<Object?> get props => [projects, isLoading, errorMessage, successMessage]; // Список полей
}                                                        // Конец класса ProjectsState

