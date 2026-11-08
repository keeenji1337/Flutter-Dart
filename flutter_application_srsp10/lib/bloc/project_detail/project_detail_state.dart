import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов состояния
import '../../database/app_database.dart';               // Сущности Drift базы данных
import '../../models/project_member_with_user.dart';        // Модель участника проекта с профилем

// Состояние детального экрана проекта и состава его участников
class ProjectDetailState extends Equatable {             // Состояние экрана проекта
  final ProjectEntry? project;                           // Данные текущего проекта из SQLite
  final List<ProjectMemberWithUser> members;             // Список участников проекта с ролями и профилями
  final List<UserEntry> allUsers;                        // Полный список пользователей для диалога добавления
  final bool isLoading;                                  // Флаг загрузки данных
  final String? errorMessage;                            // Описание ошибки (например, повторное добавление)
  final String? successMessage;                          // Сообщение об успехе операции

  const ProjectDetailState({                             // Конструктор состояния
    this.project,                                        // Проект
    this.members = const [],                             // Список участников
    this.allUsers = const [],                            // Все пользователи
    this.isLoading = false,                              // Загрузка
    this.errorMessage,                                   // Ошибка
    this.successMessage,                                 // Успех
  });                                                    // Завершение конструктора

  // Копирование состояния с изменением отдельных параметров
  ProjectDetailState copyWith({                          // Метод copyWith
    ProjectEntry? project,                               // Проект
    List<ProjectMemberWithUser>? members,                // Участники
    List<UserEntry>? allUsers,                           // Все пользователи
    bool? isLoading,                                     // Флаг загрузки
    String? errorMessage,                                // Ошибка
    bool clearError = false,                             // Сброс ошибки
    String? successMessage,                              // Успех
    bool clearSuccess = false,                           // Сброс успеха
  }) {                                                   // Тело copyWith
    return ProjectDetailState(                           // Создание нового состояния
      project: project ?? this.project,                  // Проект
      members: members ?? this.members,                  // Участники
      allUsers: allUsers ?? this.allUsers,               // Все пользователи
      isLoading: isLoading ?? this.isLoading,            // Загрузка
      errorMessage:                                      // Ошибка
          clearError ? null : (errorMessage ?? this.errorMessage), // Сброс ошибки
      successMessage:                                    // Успех
          clearSuccess ? null : (successMessage ?? this.successMessage), // Сброс успеха
    );                                                   // Завершение создания
  }                                                      // Завершение copyWith

  @override                                              // Свойства
  List<Object?> get props => [                           // Список полей для сравнения
        project,                                         // Проект
        members,                                         // Участники
        allUsers,                                        // Все пользователи
        isLoading,                                       // Загрузка
        errorMessage,                                    // Ошибка
        successMessage,                                  // Успех
      ];                                                 // Завершение props
}                                                        // Конец класса ProjectDetailState

