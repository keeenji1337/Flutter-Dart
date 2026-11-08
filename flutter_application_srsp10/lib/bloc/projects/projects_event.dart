import 'package:equatable/equatable.dart';              // Базовый класс для сравнения событий BLoC
import '../../models/project_status.dart';                  // Перечисление статусов проекта

// Базовый класс событий для BLoC проектов
abstract class ProjectsEvent extends Equatable {         // Корневой интерфейс событий проектов
  const ProjectsEvent();                                 // Базовый конструктор

  @override                                              // Свойства события
  List<Object?> get props => [];                         // Пустой список свойств
}                                                        // Конец ProjectsEvent

// Событие старта прослушивания реактивного потока проектов
class LoadProjectsEvent extends ProjectsEvent {          // Загрузка и watchAllProjects()
  const LoadProjectsEvent();                             // Конструктор
}                                                        // Конец LoadProjectsEvent

// Событие создания нового проекта
class CreateProjectEvent extends ProjectsEvent {         // Создание проекта
  final String name;                                     // Название
  final String description;                              // Описание
  final DateTime? completionDate;                        // Дата завершения
  final ProjectStatus status;                            // Статус проекта

  const CreateProjectEvent({                             // Конструктор события создания
    required this.name,                                  // Обязательное имя
    required this.description,                           // Обязательное описание
    this.completionDate,                                 // Опциональная дата дедлайна
    this.status = ProjectStatus.active,                  // Статус по умолчанию — активный
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [name, description, completionDate, status]; // Список полей
}                                                        // Конец CreateProjectEvent

// Событие обновления существующего проекта
class UpdateProjectEvent extends ProjectsEvent {         // Редактирование проекта
  final int id;                                          // ID проекта
  final String name;                                     // Название
  final String description;                              // Описание
  final DateTime? completionDate;                        // Дата завершения
  final ProjectStatus status;                            // Статус

  const UpdateProjectEvent({                             // Конструктор обновления
    required this.id,                                    // ID
    required this.name,                                  // Имя
    required this.description,                           // Описание
    this.completionDate,                                 // Дедлайн
    required this.status,                                // Статус
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [id, name, description, completionDate, status]; // Список полей
}                                                        // Конец UpdateProjectEvent

// Событие удаления проекта
class DeleteProjectEvent extends ProjectsEvent {         // Удаление проекта
  final int id;                                          // ID удаляемого проекта

  const DeleteProjectEvent(this.id);                     // Конструктор события удаления

  @override                                              // Свойства
  List<Object?> get props => [id];                       // Сравнение по ID
}                                                        // Конец DeleteProjectEvent

