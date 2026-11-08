import 'package:equatable/equatable.dart';              // Базовый класс для сравнения событий BLoC
import '../../models/project_role.dart';                    // Перечисление ролей участников проекта

// Базовый класс событий экрана деталей проекта
abstract class ProjectDetailEvent extends Equatable {    // Корневой класс событий
  const ProjectDetailEvent();                            // Конструктор

  @override                                              // Свойства
  List<Object?> get props => [];                         // Пустой список свойств
}                                                        // Конец ProjectDetailEvent

// Событие загрузки деталей проекта и подписки на его участников
class LoadProjectDetailEvent extends ProjectDetailEvent { // Инициализирует загрузку экрана
  final int projectId;                                   // ID открываемого проекта

  const LoadProjectDetailEvent(this.projectId);          // Конструктор события

  @override                                              // Свойства
  List<Object?> get props => [projectId];                // Сравнение по ID
}                                                        // Конец LoadProjectDetailEvent

// Событие добавления пользователя в участники проекта
class AddMemberEvent extends ProjectDetailEvent {        // Добавление нового участника в команду
  final int projectId;                                   // ID проекта
  final int userId;                                      // ID добавляемого пользователя
  final ProjectRole role;                                // Назначаемая роль

  const AddMemberEvent({                                 // Конструктор добавления
    required this.projectId,                             // Проект
    required this.userId,                                // Пользователь
    this.role = ProjectRole.member,                      // Роль по умолчанию — member
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [projectId, userId, role];  // Список полей
}                                                        // Конец AddMemberEvent

// Событие исключения участника из команды проекта
class RemoveMemberEvent extends ProjectDetailEvent {     // Удаление участника из проекта
  final int projectId;                                   // ID проекта
  final int userId;                                      // ID удаляемого пользователя

  const RemoveMemberEvent({                              // Конструктор удаления
    required this.projectId,                             // Проект
    required this.userId,                                // Пользователь
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [projectId, userId];        // Поля
}                                                        // Конец RemoveMemberEvent

// Событие изменения роли участника в проекте
class UpdateMemberRoleEvent extends ProjectDetailEvent { // Смена роли (Owner, Admin, Member)
  final int projectId;                                   // ID проекта
  final int userId;                                      // ID участника
  final ProjectRole newRole;                             // Новая роль

  const UpdateMemberRoleEvent({                          // Конструктор обновления роли
    required this.projectId,                             // Проект
    required this.userId,                                // Пользователь
    required this.newRole,                               // Новая роль
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [projectId, userId, newRole]; // Поля
}                                                        // Конец UpdateMemberRoleEvent

