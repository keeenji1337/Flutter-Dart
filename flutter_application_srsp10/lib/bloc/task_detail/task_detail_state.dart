import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов состояния
import '../../database/app_database.dart';               // Сущности Drift базы данных
import '../../models/comment_with_author.dart';              // Модель комментария с именем автора
import '../../models/project_member_with_user.dart';        // Модель участника проекта
import '../../models/task_history_with_user.dart';          // Модель истории с именем автора
import '../../models/task_with_details.dart';            // Обогащенная модель задачи

// Состояние детального экрана задачи
class TaskDetailState extends Equatable {                // Состояние со всеми данными задачи
  final TaskWithDetails? task;                           // Данные задачи с проектом и исполнителем
  final List<TaskHistoryWithUser> history;               // Полный журнал аудита изменений задачи
  final List<CommentWithAuthor> comments;                // Список комментариев с авторами
  final List<AttachmentEntry> attachments;               // Список прикрепленных файлов
  final List<ProjectMemberWithUser> projectMembers;      // Участники проекта для переназначения исполнителя
  final bool isLoading;                                  // Индикатор загрузки
  final String? errorMessage;                            // Описание ошибки
  final String? successMessage;                          // Сообщение об успехе

  const TaskDetailState({                                // Конструктор состояния
    this.task,                                           // Задача
    this.history = const [],                             // История
    this.comments = const [],                            // Комментарии
    this.attachments = const [],                         // Вложения
    this.projectMembers = const [],                      // Участники
    this.isLoading = false,                              // Загрузка
    this.errorMessage,                                   // Ошибка
    this.successMessage,                                 // Успех
  });                                                    // Завершение конструктора

  // Метод иммутабельного копирования состояния
  TaskDetailState copyWith({                             // Метод copyWith
    TaskWithDetails? task,                               // Задача
    List<TaskHistoryWithUser>? history,                  // История
    List<CommentWithAuthor>? comments,                   // Комментарии
    List<AttachmentEntry>? attachments,                  // Вложения
    List<ProjectMemberWithUser>? projectMembers,         // Участники
    bool? isLoading,                                     // Загрузка
    String? errorMessage,                                // Ошибка
    bool clearError = false,                             // Сброс ошибки
    String? successMessage,                              // Успех
    bool clearSuccess = false,                           // Сброс успеха
  }) {                                                   // Тело copyWith
    return TaskDetailState(                              // Создание состояния
      task: task ?? this.task,                           // Задача
      history: history ?? this.history,                  // История
      comments: comments ?? this.comments,               // Комментарии
      attachments: attachments ?? this.attachments,      // Вложения
      projectMembers: projectMembers ?? this.projectMembers, // Участники
      isLoading: isLoading ?? this.isLoading,            // Загрузка
      errorMessage:                                      // Ошибка
          clearError ? null : (errorMessage ?? this.errorMessage), // Сброс ошибки
      successMessage:                                    // Успех
          clearSuccess ? null : (successMessage ?? this.successMessage), // Сброс успеха
    );                                                   // Завершение создания
  }                                                      // Завершение copyWith

  @override                                              // Свойства для сравнения
  List<Object?> get props => [                           // Список полей
        task,                                            // Задача
        history,                                         // История
        comments,                                        // Комментарии
        attachments,                                     // Вложения
        projectMembers,                                  // Участники
        isLoading,                                       // Загрузка
        errorMessage,                                    // Ошибка
        successMessage,                                  // Успех
      ];                                                 // Завершение props
}                                                        // Конец класса TaskDetailState

