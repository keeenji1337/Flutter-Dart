import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов по значениям
import 'project_role.dart';                             // Роль участника в проекте

// Доменная модель участника проекта, объединяющая данные членства и профиль пользователя
class ProjectMemberWithUser extends Equatable {          // Модель с поддержкой сравнения по значениям
  final int memberRecordId;                              // ID записи в таблице project_members
  final int projectId;                                   // ID проекта, к которому привязан участник
  final int userId;                                      // ID связанного пользователя из таблицы users
  final String userName;                                 // Отображаемое имя пользователя
  final String userEmail;                                // Адрес электронной почты пользователя
  final ProjectRole role;                                // Назначенная роль (owner, admin, member)
  final DateTime joinedAt;                               // Дата и время добавления в команду проекта

  const ProjectMemberWithUser({                          // Конструктор объединенной модели участника
    required this.memberRecordId,                        // Обязательный ID записи членства
    required this.projectId,                             // Обязательный ID проекта
    required this.userId,                                // Обязательный ID пользователя
    required this.userName,                              // Обязательное имя пользователя
    required this.userEmail,                             // Обязательный email пользователя
    required this.role,                                  // Обязательная роль
    required this.joinedAt,                              // Обязательная дата вступления
  });                                                    // Завершение конструктора

  @override                                              // Свойства для проверки эквивалентности
  List<Object?> get props => [                           // Список сравниваемых свойств
        memberRecordId,                                  // ID записи связи
        projectId,                                       // ID проекта
        userId,                                          // ID пользователя
        userName,                                        // Имя
        userEmail,                                       // Почта
        role,                                            // Роль
        joinedAt,                                        // Дата добавления
      ];                                                 // Завершение списка props
}                                                        // Конец класса ProjectMemberWithUser

