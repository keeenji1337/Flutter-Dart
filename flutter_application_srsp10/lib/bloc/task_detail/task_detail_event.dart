import 'package:equatable/equatable.dart';              // Базовый класс для сравнения событий BLoC
import '../../models/task_priority.dart';                // Перечисление приоритетов задач
import '../../models/task_status.dart';                  // Перечисление статусов задач

// Базовый класс событий экрана деталей задачи
abstract class TaskDetailEvent extends Equatable {       // Корневой класс событий экрана задачи
  const TaskDetailEvent();                               // Базовый конструктор

  @override                                              // Свойства
  List<Object?> get props => [];                         // Пустой список свойств
}                                                        // Конец TaskDetailEvent

// Событие загрузки подробной информации о задаче и подписки на ее историю, комментарии и файлы
class LoadTaskDetailEvent extends TaskDetailEvent {      // Инициализация экрана задачи
  final int taskId;                                      // ID задачи

  const LoadTaskDetailEvent(this.taskId);                // Конструктор

  @override                                              // Свойства
  List<Object?> get props => [taskId];                   // Сравнение по ID
}                                                        // Конец LoadTaskDetailEvent

// Событие изменения статуса задачи с фиксацией в истории (п. 2.4)
class ChangeTaskStatusEvent extends TaskDetailEvent {    // Смена статуса задачи
  final int taskId;                                      // ID задачи
  final TaskStatus newStatus;                            // Новый статус
  final int? userId;                                     // Пользователь

  const ChangeTaskStatusEvent({                          // Конструктор
    required this.taskId,                                // Задача
    required this.newStatus,                             // Статус
    this.userId,                                         // Пользователь
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [taskId, newStatus, userId];// Поля
}                                                        // Конец ChangeTaskStatusEvent

// Событие атомарного переназначения исполнителя (п. 4.1)
class ReassignTaskEvent extends TaskDetailEvent {        // Переназначение задачи
  final int taskId;                                      // ID задачи
  final int? newAssigneeId;                              // Новый исполнитель
  final int? userId;                                     // Пользователь

  const ReassignTaskEvent({                              // Конструктор
    required this.taskId,                                // Задача
    required this.newAssigneeId,                         // Новый исполнитель
    this.userId,                                         // Пользователь
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [taskId, newAssigneeId, userId]; // Поля
}                                                        // Конец ReassignTaskEvent

// Событие обновления текстовой информации задачи
class UpdateTaskInfoEvent extends TaskDetailEvent {      // Редактирование задачи
  final int taskId;                                      // ID задачи
  final String name;                                     // Новое название
  final String description;                              // Новое описание
  final TaskPriority priority;                           // Новый приоритет
  final DateTime deadline;                               // Новый дедлайн

  const UpdateTaskInfoEvent({                            // Конструктор
    required this.taskId,                                // Задача
    required this.name,                                  // Название
    required this.description,                           // Описание
    required this.priority,                              // Приоритет
    required this.deadline,                              // Дедлайн
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [taskId, name, description, priority, deadline]; // Поля
}                                                        // Конец UpdateTaskInfoEvent

// Событие добавления комментария к задаче (п. 2.5)
class AddCommentEvent extends TaskDetailEvent {          // Публикация комментария
  final int taskId;                                      // ID задачи
  final int authorId;                                    // ID автора комментария
  final String text;                                     // Текст комментария

  const AddCommentEvent({                                // Конструктор
    required this.taskId,                                // Задача
    required this.authorId,                              // Автор
    required this.text,                                  // Текст
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [taskId, authorId, text];   // Поля
}                                                        // Конец AddCommentEvent

// Событие удаления комментария автором (п. 2.5)
class DeleteCommentEvent extends TaskDetailEvent {       // Удаление комментария
  final int commentId;                                   // ID комментария
  final int currentUserId;                               // ID текущего пользователя (проверка авторства)

  const DeleteCommentEvent({                             // Конструктор
    required this.commentId,                             // Комментарий
    required this.currentUserId,                         // Автор
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [commentId, currentUserId]; // Поля
}                                                        // Конец DeleteCommentEvent

// Событие прикрепления файла-вложения к задаче (п. 2.6)
class AddAttachmentEvent extends TaskDetailEvent {       // Добавление файла
  final int taskId;                                      // ID задачи
  final String fileName;                                 // Имя файла
  final String filePath;                                 // Локальный путь к файлу

  const AddAttachmentEvent({                             // Конструктор
    required this.taskId,                                // Задача
    required this.fileName,                              // Имя
    required this.filePath,                              // Путь
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [taskId, fileName, filePath]; // Поля
}                                                        // Конец AddAttachmentEvent

// Событие удаления вложения
class DeleteAttachmentEvent extends TaskDetailEvent {    // Удаление файла
  final int attachmentId;                                // ID вложения

  const DeleteAttachmentEvent(this.attachmentId);        // Конструктор

  @override                                              // Свойства
  List<Object?> get props => [attachmentId];             // Поля
}                                                        // Конец DeleteAttachmentEvent

// Событие отмены последнего изменения статуса задачи (Undo, п. 5.2)
class UndoDetailStatusEvent extends TaskDetailEvent {    // Отмена изменения статуса
  final int taskId;                                      // ID задачи
  final int? userId;                                     // Пользователь

  const UndoDetailStatusEvent({                          // Конструктор
    required this.taskId,                                // Задача
    this.userId,                                         // Пользователь
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [taskId, userId];           // Поля
}                                                        // Конец UndoDetailStatusEvent

