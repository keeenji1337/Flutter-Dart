import 'package:equatable/equatable.dart';              // Базовый класс для сравнения событий BLoC

// Базовый класс событий корзины задач (Soft Delete)
abstract class TrashEvent extends Equatable {            // Корневой класс событий корзины
  const TrashEvent();                                    // Базовый конструктор

  @override                                              // Свойства
  List<Object?> get props => [];                         // Пустой список свойств
}                                                        // Конец TrashEvent

// Событие загрузки удаленных задач
class LoadTrashTasksEvent extends TrashEvent {           // Запуск реактивной выборки из корзины
  const LoadTrashTasksEvent();                           // Конструктор
}                                                        // Конец LoadTrashTasksEvent

// Событие восстановления задачи из корзины (сброс deletedAt в null)
class RestoreTrashTaskEvent extends TrashEvent {         // Восстановление задачи
  final int taskId;                                      // ID восстанавливаемой задачи

  const RestoreTrashTaskEvent(this.taskId);              // Конструктор

  @override                                              // Свойства
  List<Object?> get props => [taskId];                   // Сравнение по ID
}                                                        // Конец RestoreTrashTaskEvent

// Событие окончательного (физического) удаления задачи из SQLite
class HardDeleteTrashTaskEvent extends TrashEvent {      // Окончательное удаление задачи
  final int taskId;                                      // ID задачи

  const HardDeleteTrashTaskEvent(this.taskId);           // Конструктор

  @override                                              // Свойства
  List<Object?> get props => [taskId];                   // Сравнение по ID
}                                                        // Конец HardDeleteTrashTaskEvent

