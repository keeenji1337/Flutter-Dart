import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов по значениям
import 'task_priority.dart';                             // Модель приоритета задач
import 'task_status.dart';                               // Модель статуса задач

// Поля доступные для сортировки списка задач
enum TaskSortField {                                     // Перечисление доступных полей сортировки
  createdAt,                                             // Сортировка по дате создания задачи
  deadline,                                              // Сортировка по дате дедлайна задачи
}                                                        // Конец TaskSortField

// Модель параметров для фильтрации, поиска, сортировки и пагинации задач
class TaskFilter extends Equatable {                     // Неизменяемая модель фильтрации с поддержкой Equatable
  final int? projectId;                                  // Идентификатор проекта для фильтрации (null — все проекты)
  final int? assigneeId;                                 // Идентификатор исполнителя (null — все исполнители)
  final TaskStatus? status;                              // Фильтр по статусу задачи
  final TaskPriority? priority;                          // Фильтр по приоритету задачи
  final String? searchQuery;                             // Поисковый запрос по названию и описанию
  final TaskSortField sortField;                         // Выбранное поле для сортировки записей
  final bool sortAscending;                              // Направление сортировки (true — по возрастанию)
  final int limit;                                       // Количество записей на странице (пагинация)
  final int offset;                                      // Смещение выборки от начала (пагинация)
  final bool includeDeleted;                             // Признак выборки из корзины (удаленные задачи)

  const TaskFilter({                                     // Конструктор с параметрами по умолчанию
    this.projectId,                                      // Идентификатор проекта
    this.assigneeId,                                     // Идентификатор исполнителя
    this.status,                                         // Выбранный статус
    this.priority,                                       // Выбранный приоритет
    this.searchQuery,                                    // Текст поиска
    this.sortField = TaskSortField.createdAt,            // По умолчанию сортируем по дате создания
    this.sortAscending = false,                          // По умолчанию новые задачи первыми (desc)
    this.limit = 50,                                     // По умолчанию 50 записей на страницу
    this.offset = 0,                                     // Начальное смещение пагинации
    this.includeDeleted = false,                         // По умолчанию только активные задачи
  });                                                    // Завершение конструктора

  // Метод копирования с изменением отдельных параметров
  TaskFilter copyWith({                                  // Создает новый экземпляр фильтра с обновленными полями
    int? projectId,                                      // Новый ID проекта
    bool clearProject = false,                           // Флаг сброса фильтра по проекту
    int? assigneeId,                                     // Новый ID исполнителя
    bool clearAssignee = false,                          // Флаг сброса фильтра по исполнителю
    TaskStatus? status,                                  // Новый статус задачи
    bool clearStatus = false,                            // Флаг сброса статуса
    TaskPriority? priority,                              // Новый приоритет
    bool clearPriority = false,                          // Флаг сброса приоритета
    String? searchQuery,                                 // Новый поисковый запрос
    bool clearSearch = false,                            // Флаг очистки поискового запроса
    TaskSortField? sortField,                            // Новое поле сортировки
    bool? sortAscending,                                 // Новое направление сортировки
    int? limit,                                          // Новый лимит пагинации
    int? offset,                                         // Новое смещение пагинации
    bool? includeDeleted,                                // Новый флаг отображения удаленных
  }) {                                                   // Тело метода copyWith
    return TaskFilter(                                   // Возвращаем обновленный объект
      projectId: clearProject ? null : (projectId ?? this.projectId), // Обновление или сброс проекта
      assigneeId: clearAssignee ? null : (assigneeId ?? this.assigneeId), // Обновление или сброс исполнителя
      status: clearStatus ? null : (status ?? this.status), // Обновление или сброс статуса
      priority: clearPriority ? null : (priority ?? this.priority), // Обновление или сброс приоритета
      searchQuery: clearSearch ? null : (searchQuery ?? this.searchQuery), // Обновление или сброс поиска
      sortField: sortField ?? this.sortField,            // Сохранение или обновление поля сортировки
      sortAscending: sortAscending ?? this.sortAscending,// Сохранение или обновление направления
      limit: limit ?? this.limit,                        // Сохранение или обновление лимита
      offset: offset ?? this.offset,                     // Сохранение или обновление оффсета
      includeDeleted: includeDeleted ?? this.includeDeleted, // Сохранение или обновление флага корзины
    );                                                   // Завершение создания копии
  }                                                      // Завершение copyWith

  @override                                              // Переопределение списка свойств для сравнения
  List<Object?> get props => [                           // Список полей объекта для генерации хеша и равенства
        projectId,                                       // Сравнение по projectId
        assigneeId,                                      // Сравнение по assigneeId
        status,                                          // Сравнение по status
        priority,                                        // Сравнение по priority
        searchQuery,                                     // Сравнение по поисковой строке
        sortField,                                       // Сравнение по полю сортировки
        sortAscending,                                   // Сравнение по направлению сортировки
        limit,                                           // Сравнение по лимиту
        offset,                                          // Сравнение по смещению
        includeDeleted,                                  // Сравнение по признаку корзины
      ];                                                 // Завершение списка props
}                                                        // Конец класса TaskFilter
