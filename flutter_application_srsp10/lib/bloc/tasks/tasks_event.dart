import 'package:equatable/equatable.dart';              // Базовый класс для сравнения событий BLoC
import '../../models/task_filter.dart';                  // Модель параметров фильтрации и пагинации
import '../../models/task_priority.dart';                // Перечисление приоритетов задач
import '../../models/task_status.dart';                  // Перечисление статусов задач

// Базовый класс событий для BLoC задач
abstract class TasksEvent extends Equatable {            // Корневой интерфейс событий задач
  const TasksEvent();                                    // Базовый конструктор

  @override                                              // Свойства события
  List<Object?> get props => [];                         // Пустой список
}                                                        // Конец TasksEvent

// Событие инициализации или перезапуска выборки задач с фильтром
class LoadTasksEvent extends TasksEvent {                // Загружает задачи и открывает реактивную подписку
  final TaskFilter? filter;                              // Опциональный новый фильтр

  const LoadTasksEvent([this.filter]);                   // Конструктор

  @override                                              // Свойства
  List<Object?> get props => [filter];                   // Сравнение по фильтру
}                                                        // Конец LoadTasksEvent

// Событие изменения параметров фильтрации (проект, исполнитель, статус, приоритет)
class FilterChangedEvent extends TasksEvent {            // Обновление фильтров
  final TaskFilter filter;                               // Новый объект фильтрации

  const FilterChangedEvent(this.filter);                 // Конструктор

  @override                                              // Свойства
  List<Object?> get props => [filter];                   // Сравнение
}                                                        // Конец FilterChangedEvent

// Событие ввода текста поиска по названию и описанию
class SearchQueryChangedEvent extends TasksEvent {       // Поисковая строка
  final String query;                                    // Текст поискового запроса

  const SearchQueryChangedEvent(this.query);             // Конструктор

  @override                                              // Свойства
  List<Object?> get props => [query];                    // Сравнение
}                                                        // Конец SearchQueryChangedEvent

// Событие переключения на следующую страницу пагинации (п. 4.4)
class NextPageEvent extends TasksEvent {                 // Пагинация: следующая страница
  const NextPageEvent();                                 // Конструктор
}                                                        // Конец NextPageEvent

// Событие переключения на предыдущую страницу пагинации
class PreviousPageEvent extends TasksEvent {             // Пагинация: назад
  const PreviousPageEvent();                             // Конструктор
}                                                        // Конец PreviousPageEvent

// Событие создания новой задачи
class CreateTaskEvent extends TasksEvent {               // Создание задачи
  final String name;                                     // Название задачи
  final String description;                              // Описание
  final int projectId;                                   // ID проекта
  final int? assigneeId;                                 // ID исполнителя
  final TaskPriority priority;                           // Приоритет
  final TaskStatus status;                               // Начальный статус
  final DateTime deadline;                               // Дедлайн
  final int? creatorUserId;                              // ID создателя

  const CreateTaskEvent({                                // Конструктор создания задачи
    required this.name,                                  // Обязательное имя
    required this.description,                           // Обязательное описание
    required this.projectId,                             // Обязательный проект
    this.assigneeId,                                     // Опциональный исполнитель
    this.priority = TaskPriority.medium,                 // По умолчанию medium
    this.status = TaskStatus.todo,                       // По умолчанию todo
    required this.deadline,                              // Обязательный дедлайн
    this.creatorUserId,                                  // Создатель
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [                           // Список полей для сравнения
        name,                                            // Название
        description,                                     // Описание
        projectId,                                       // Проект
        assigneeId,                                      // Исполнитель
        priority,                                        // Приоритет
        status,                                          // Статус
        deadline,                                        // Дедлайн
        creatorUserId,                                   // Создатель
      ];                                                 // Завершение props
}                                                        // Конец CreateTaskEvent

// Событие быстрого изменения статуса задачи из списка
class QuickChangeStatusEvent extends TasksEvent {        // Смена статуса задачи
  final int taskId;                                      // ID задачи
  final TaskStatus newStatus;                            // Новый статус
  final int? userId;                                     // Пользователь

  const QuickChangeStatusEvent({                         // Конструктор
    required this.taskId,                                // ID задачи
    required this.newStatus,                             // Статус
    this.userId,                                         // Пользователь
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [taskId, newStatus, userId];// Список полей
}                                                        // Конец QuickChangeStatusEvent

// Событие отмены последнего изменения статуса (Undo, п. 5.2)
class UndoLastStatusEvent extends TasksEvent {           // Отмена изменения статуса
  final int taskId;                                      // ID задачи
  final int? userId;                                     // Пользователь

  const UndoLastStatusEvent({                            // Конструктор Undo
    required this.taskId,                                // Задача
    this.userId,                                         // Пользователь
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [taskId, userId];           // Список полей
}                                                        // Конец UndoLastStatusEvent

// Событие перемещения задачи в корзину (Soft Delete, п. 5.1)
class SoftDeleteTaskEvent extends TasksEvent {           // Перемещение в корзину
  final int taskId;                                      // ID задачи

  const SoftDeleteTaskEvent(this.taskId);                // Конструктор

  @override                                              // Свойства
  List<Object?> get props => [taskId];                   // Сравнение по ID
}                                                        // Конец SoftDeleteTaskEvent

