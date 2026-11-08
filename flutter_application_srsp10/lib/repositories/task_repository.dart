import 'package:drift/drift.dart';                           // Средства построения типобезопасных SQL-запросов Drift
import '../core/errors/exceptions.dart';                  // Кастомные исключения доменных правил и ограничений
import '../core/utils/date_formatter.dart';               // Утилиты работы с датами и приведения к суткам
import '../database/app_database.dart';                  // Основной класс базы данных Drift
import '../models/comment_with_author.dart';              // Модель комментария с профилем автора
import '../models/task_filter.dart';                     // Модель параметров фильтрации, поиска и пагинации
import '../models/task_history_with_user.dart';          // Модель записи аудита с именем исполнителя
import '../models/task_priority.dart';                   // Перечисление уровней приоритета задач
import '../models/task_status.dart';                     // Перечисление статусов выполнения задач
import '../models/task_with_details.dart';                // Модель задачи с названиями проекта и исполнителя

// Репозиторий для управления задачами, историей, комментариями и файлами в TaskFlow
class TaskRepository {                                   // Класс слоя данных для работы с задачами
  final AppDatabase db;                                  // Ссылка на синглтон базы данных Drift

  TaskRepository(this.db);                               // Внедрение зависимости AppDatabase через конструктор

  // ---------------------------------------------------------------------------
  // СОЗДАНИЕ И ОБНОВЛЕНИЕ ЗАДАЧ С ТРАНЗАКЦИЯМИ И ПРОВЕРКАМИ ЦЕЛОСТНОСТИ
  // ---------------------------------------------------------------------------

  // Создание новой задачи в атомарной транзакции с добавлением первой записи истории
  Future<TaskEntry> createTask({                         // Метод создания задачи
    required String name,                                // Название задачи
    required String description,                         // Описание задачи
    required int projectId,                              // ID проекта (обязателен, п. 5.4)
    int? assigneeId,                                     // ID исполнителя (опционален, п. 2.3)
    TaskPriority priority = TaskPriority.medium,         // Приоритет задачи (по умолчанию medium)
    TaskStatus status = TaskStatus.todo,                 // Статус задачи (по умолчанию todo)
    required DateTime deadline,                          // Срок выполнения задачи (дедлайн)
    int? creatorUserId,                                  // ID пользователя, создавшего задачу
  }) async {                                             // Асинхронное тело создания задачи
    // Требование 5.4: Запретить создание задачи без проекта
    final project = await (db.select(db.projects)        // Проверка существования проекта в БД
          ..where((tbl) => tbl.id.equals(projectId)))    // Поиск по projectId
        .getSingleOrNull();                              // Получение проекта или null
    if (project == null) {                               // Если проект не найден
      throw TaskWithoutProjectException();               // Выбрасываем исключение отсутствия проекта
    }                                                    // Конец проверки проекта

    // Требование 2.3 и 5.4: Исполнителем задачи может быть только пользователь из этого проекта
    if (assigneeId != null) {                            // Если назначен исполнитель
      await _validateAssigneeInProject(                  // Проверяем членство в проектной команде
        projectId: projectId,                            // Проверяемый проект
        userId: assigneeId,                              // Проверяемый исполнитель
      );                                                 // Завершение валидации членства

      // Требование 5.3: Запретить назначение если на дату дедлайна уже есть 3 незавершенные задачи
      await _validateAssigneeDeadlineLimit(              // Проверка загруженности исполнителя на дату
        assigneeId: assigneeId,                          // Исполнитель
        deadline: deadline,                              // Дата дедлайна
      );                                                 // Завершение валидации дедлайна
    }                                                    // Конец проверки исполнителя

    // Требование 4.1: Создание задачи и добавление первой записи истории В ОДНОЙ ТРАНЗАКЦИИ
    return await db.transaction(() async {               // Открываем атомарную транзакцию Drift/SQLite
      final taskCompanion = TasksCompanion.insert(       // Создаем Companion для вставки задачи
        name: name.trim(),                               // Название
        description: description.trim(),                 // Описание
        projectId: projectId,                            // Проект
        assigneeId: assigneeId != null                   // Исполнитель
            ? Value(assigneeId)                          // Значение если задано
            : const Value.absent(),                      // Иначе absent (null)
        priority: Value(priority),                       // Приоритет задачи
        status: Value(status),                           // Начальный статус
        deadline: deadline,                              // Дедлайн
      );                                                 // Завершение taskCompanion

      final createdTaskId =                              // Вставляем задачу и получаем ее сгенерированный ID
          await db.into(db.tasks).insert(taskCompanion); // Вставка строки в таблицу tasks

      // Добавление первой записи в журнал истории изменений
      final historyCompanion =                           // Создаем Companion для аудита создания задачи
          TaskHistoriesCompanion.insert(                 // Вставка в таблицу task_histories
        taskId: createdTaskId,                           // ID только что созданной задачи
        oldStatus: const Value.absent(),                 // Предыдущий статус отсутствует (null)
        newStatus: status.name,                          // Текущий статус
        changedByUserId: creatorUserId != null           // Автор действия
            ? Value(creatorUserId)                       // Значение автора
            : const Value.absent(),                      // Отсутствует
        details: const Value('Задача создана'),          // Текстовое описание первого события
      );                                                 // Завершение historyCompanion

      await db.into(db.taskHistories).insert(historyCompanion); // Вставка записи аудита в той же транзакции

      final createdTask = await (db.select(db.tasks)     // Извлекаем созданную задачу из БД
            ..where((tbl) => tbl.id.equals(createdTaskId))) // Фильтр по ID
          .getSingle();                                  // Получение сущности задачи
      return createdTask;                                // Возврат созданной задачи из транзакции
    });                                                  // Завершение атомарной транзакции
  }                                                      // Конец createTask

  // Атомарное переназначение исполнителя с проверкой членства и записью в историю (п. 4.1)
  Future<void> reassignTask({                            // Метод переназначения исполнителя
    required int taskId,                                 // Идентификатор задачи
    required int? newAssigneeId,                         // Новый исполнитель (или null для снятия)
    required int? changedByUserId,                       // Пользователь, выполнивший переназначение
  }) async {                                             // Асинхронное тело переназначения
    final task = await (db.select(db.tasks)              // Получаем текущие данные задачи
          ..where((tbl) => tbl.id.equals(taskId)))       // Поиск по taskId
        .getSingleOrNull();                              // Извлечение задачи
    if (task == null) return;                            // Если задача не найдена, завершаем

    if (newAssigneeId != null) {                         // Если назначается конкретный человек
      // Проверка членства в проекте (Требование 2.3, 4.1, 5.4)
      await _validateAssigneeInProject(                  // Валидация участия в проекте задачи
        projectId: task.projectId,                       // Проект текущей задачи
        userId: newAssigneeId,                           // Назначаемый пользователь
      );                                                 // Завершение валидации членства

      // Проверка лимита 3 задач на дату дедлайна (Требование 5.3)
      if (task.status.isIncomplete) {                    // Проверяем только для незавершенных задач
        await _validateAssigneeDeadlineLimit(            // Валидация лимита загрузки
          assigneeId: newAssigneeId,                     // Новый исполнитель
          deadline: task.deadline,                       // Дедлайн задачи
          excludeTaskId: task.id,                        // Исключаем саму задачу из подсчета
        );                                               // Завершение валидации
      }                                                  // Конец проверки isIncomplete
    }                                                    // Конец проверки newAssigneeId

    // Выполнение обновления исполнителя и записи истории В ОДНОЙ ТРАНЗАКЦИИ
    await db.transaction(() async {                      // Атомарная транзакция SQLite
      await (db.update(db.tasks)..where((tbl) => tbl.id.equals(taskId))).write( // Обновление задачи
            TasksCompanion(                              // Передача обновляемых полей
              assigneeId: Value(newAssigneeId),          // Новый ID исполнителя
              updatedAt: Value(DateTime.now()),          // Обновление даты модификации
            ),                                           // Завершение companion
          );                                             // Завершение write

      final details = newAssigneeId == null              // Описание изменения в аудите
          ? 'Исполнитель снят'                           // Сообщение при сбросе
          : 'Назначен новый исполнитель (ID: $newAssigneeId)'; // Сообщение при новом исполнителе

      await db.into(db.taskHistories).insert(            // Добавление записи в историю
            TaskHistoriesCompanion.insert(               // Companion истории
              taskId: taskId,                            // ID задачи
              oldStatus: Value(task.status.name),        // Статус задачи
              newStatus: task.status.name,               // Статус задачи не менялся
              changedByUserId: changedByUserId != null   // Кто изменил
                  ? Value(changedByUserId)               // Значение
                  : const Value.absent(),                // Отсутствует
              details: Value(details),                   // Описание переназначения
            ),                                           // Завершение companion
          );                                             // Завершение insert
    });                                                  // Завершение транзакции
  }                                                      // Конец reassignTask

  // Изменение статуса задачи с автоматической записью истории (п. 2.4)
  Future<void> updateTaskStatus({                        // Метод смены статуса задачи
    required int taskId,                                 // Идентификатор задачи
    required TaskStatus newStatus,                       // Новый статус задачи
    required int? changedByUserId,                       // ID пользователя, сменившего статус
  }) async {                                             // Асинхронное тело смены статуса
    final task = await (db.select(db.tasks)              // Получаем текущие данные задачи
          ..where((tbl) => tbl.id.equals(taskId)))       // Поиск по taskId
        .getSingleOrNull();                              // Извлечение задачи
    if (task == null || task.status == newStatus) return;// Если задача не найдена или статус тот же, выходим

    await db.transaction(() async {                      // Транзакция смены статуса и аудита
      await (db.update(db.tasks)..where((tbl) => tbl.id.equals(taskId))).write( // Обновление задачи
            TasksCompanion(                              // Companion обновления
              status: Value(newStatus),                  // Новый статус
              updatedAt: Value(DateTime.now()),          // Дата изменения
            ),                                           // Завершение companion
          );                                             // Завершение write

      await db.into(db.taskHistories).insert(            // Вставка записи в таблицу истории
            TaskHistoriesCompanion.insert(               // Companion истории
              taskId: taskId,                            // ID задачи
              oldStatus: Value(task.status.name),        // Предыдущий статус задачи
              newStatus: newStatus.name,                 // Новый установленный статус
              changedByUserId: changedByUserId != null   // Кто совершил изменение
                  ? Value(changedByUserId)               // Значение ID пользователя
                  : const Value.absent(),                // Отсутствует
              details: Value(                            // Текст описания изменения
                'Статус изменен с "${task.status.displayName}" на "${newStatus.displayName}"', // Текст аудита
              ),                                         // Завершение details
            ),                                           // Завершение companion
          );                                             // Завершение вставки истории
    });                                                  // Завершение транзакции
  }                                                      // Конец updateTaskStatus

  // Отмена последнего изменения статуса задачи (Undo, п. 5.2)
  Future<void> undoLastStatusChange({                    // Метод отката последнего статуса задачи
    required int taskId,                                 // Идентификатор задачи
    required int? requestedByUserId,                     // Пользователь запросивший отмену
  }) async {                                             // Асинхронное тело Undo
    // Находим последнее изменение статуса задачи, где oldStatus был не null
    final historyQuery = db.select(db.taskHistories)     // Запрос к журналу истории
      ..where((tbl) =>                                   // Условия отката
          tbl.taskId.equals(taskId) &                    // Для текущей задачи
          tbl.oldStatus.isNotNull())                     // Где зафиксирован предыдущий статус
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.id)])    // Самая последняя запись первой
      ..limit(1);                                        // Ровно 1 запись

    final lastChange = await historyQuery.getSingleOrNull(); // Получение последней записи истории
    if (lastChange == null || lastChange.oldStatus == null) { // Если нет записей для отмены
      throw NoHistoryToUndoException();                  // Выбрасываем исключение невозможности отката
    }                                                    // Конец проверки истории

    final previousStatus = TaskStatus.values.firstWhere( // Восстанавливаем enum статуса из строки
      (s) => s.name == lastChange.oldStatus,             // Сопоставление по имени
      orElse: () => TaskStatus.todo,                     // Дефолт при сбое
    );                                                   // Завершение firstWhere

    await db.transaction(() async {                      // Атомарный откат в транзакции
      await (db.update(db.tasks)..where((tbl) => tbl.id.equals(taskId))).write( // Откат задачи
            TasksCompanion(                              // Companion обновления
              status: Value(previousStatus),             // Возвращаем старый статус
              updatedAt: Value(DateTime.now()),          // Дата обновления
            ),                                           // Завершение companion
          );                                             // Завершение write

      // Удаляем последнюю запись истории, статус которой был отменен
      await (db.delete(db.taskHistories)                 // Удаление строки из аудита
            ..where((tbl) => tbl.id.equals(lastChange.id))) // По ID отмененной записи
          .go();                                         // Выполнение удаления
    });                                                  // Завершение транзакции
  }                                                      // Конец undoLastStatusChange

  // Редактирование основных полей задачи (название, описание, приоритет, дедлайн)
  Future<void> updateTaskDetails({                       // Метод изменения описания и дедлайна задачи
    required int id,                                     // ID задачи
    required String name,                                // Новое название
    required String description,                         // Новое описание
    required TaskPriority priority,                      // Новый приоритет
    required DateTime deadline,                          // Новый дедлайн
  }) async {                                             // Асинхронное тело редактирования
    final existing = await (db.select(db.tasks)          // Получаем существующую задачу
          ..where((tbl) => tbl.id.equals(id)))           // Поиск по id
        .getSingleOrNull();                              // Извлечение записи
    if (existing == null) return;                        // Завершаем если не найдена

    // Если изменился дедлайн и у задачи есть исполнитель в активном статусе — проверяем лимит
    if (existing.assigneeId != null &&                   // У задачи есть исполнитель
        existing.status.isIncomplete &&                  // Задача еще не завершена
        DateFormatter.toDayKey(existing.deadline) !=     // Дедлайн изменился на другую дату
            DateFormatter.toDayKey(deadline)) {          // Сравнение дней
      await _validateAssigneeDeadlineLimit(              // Проверка лимита 3 задач на новую дату
        assigneeId: existing.assigneeId!,                // Исполнитель
        deadline: deadline,                              // Новый дедлайн
        excludeTaskId: id,                               // Исключаем редактируемую задачу
      );                                                 // Завершение валидации
    }                                                    // Конец проверки дедлайна

    await (db.update(db.tasks)..where((tbl) => tbl.id.equals(id))).write( // Обновление полей в БД
          TasksCompanion(                                // Companion с обновленными значениями
            name: Value(name.trim()),                    // Обновленное название
            description: Value(description.trim()),      // Обновленное описание
            priority: Value(priority),                   // Обновленный приоритет
            deadline: Value(deadline),                   // Обновленный дедлайн
            updatedAt: Value(DateTime.now()),            // Дата обновления
          ),                                             // Завершение companion
        );                                               // Завершение write
  }                                                      // Конец updateTaskDetails

  // ---------------------------------------------------------------------------
  // МЕХАНИЗМ КОРЗИНЫ: SOFT DELETE, ВОССТАНОВЛЕНИЕ И ПОЛНОЕ УДАЛЕНИЕ (п. 5.1)
  // ---------------------------------------------------------------------------

  // Перемещение задачи в корзину (Soft Delete)
  Future<void> softDeleteTask(int id) async {            // Помечает задачу как удаленную
    await (db.update(db.tasks)..where((tbl) => tbl.id.equals(id))).write( // Установка deleted_at
          TasksCompanion(                                // Передача даты удаления
            deletedAt: Value(DateTime.now()),            // Записываем текущую временную метку
            updatedAt: Value(DateTime.now()),            // Обновляем updatedAt
          ),                                             // Завершение companion
        );                                               // Завершение write
  }                                                      // Конец softDeleteTask

  // Восстановление задачи из корзины
  Future<void> restoreTask(int id) async {               // Сбрасывает флаг deleted_at
    await (db.update(db.tasks)..where((tbl) => tbl.id.equals(id))).write( // Очистка deleted_at
          TasksCompanion(                                // Передача null в deletedAt
            deletedAt: const Value(null),                // Сброс поля deleted_at в NULL
            updatedAt: Value(DateTime.now()),            // Обновление даты модификации
          ),                                             // Завершение companion
        );                                               // Завершение write
  }                                                      // Конец restoreTask

  // Полное (физическое) удаление задачи из базы данных SQLite
  Future<void> hardDeleteTask(int id) async {            // Окончательно удаляет строку задачи
    // Благодаря ON DELETE CASCADE связанные комментарии, вложения и история удалятся автоматически
    await (db.delete(db.tasks)..where((tbl) => tbl.id.equals(id))).go(); // Удаление строки
  }                                                      // Конец hardDeleteTask

  // ---------------------------------------------------------------------------
  // ВЫБОРКА, ФИЛЬТРАЦИЯ, СОРТИРОВКА, ПОИСК И ПАГИНАЦИЯ ЗАДАЧ (п. 2.3, 4.4)
  // ---------------------------------------------------------------------------

  // Формирование комплексного запроса выборки задач с фильтрацией и JOIN
  JoinedSelectStatement _buildTasksQuery(TaskFilter filter) { // Строит SQL SELECT с фильтрами
    final query = db.select(db.tasks).join([             // Объединение таблицы задач с проектами и исполнителями
      innerJoin(                                         // INNER JOIN с таблицей проектов
        db.projects,                                     // Проекты
        db.projects.id.equalsExp(db.tasks.projectId),    // tasks.project_id = projects.id
      ),                                                 // Завершение innerJoin
      leftOuterJoin(                                     // LEFT JOIN с таблицей исполнителей (может быть null)
        db.users,                                        // Пользователи
        db.users.id.equalsExp(db.tasks.assigneeId),      // tasks.assignee_id = users.id
      ),                                                 // Завершение leftOuterJoin
    ]);                                                  // Завершение join

    final List<Expression<bool>> predicates = [];        // Список предикатов условий WHERE

    // Условие корзины: по умолчанию исключаем удаленные задачи (п. 5.1)
    if (filter.includeDeleted) {                         // Если запрашивается корзина
      predicates.add(db.tasks.deletedAt.isNotNull());    // Только задачи с заполненным deleted_at
    } else {                                             // Иначе основной каталог активных задач
      predicates.add(db.tasks.deletedAt.isNull());       // Только задачи где deleted_at IS NULL
    }                                                    // Конец проверки корзины

    // Фильтр по проекту
    if (filter.projectId != null) {                      // Если задан конкретный проект
      predicates.add(db.tasks.projectId.equals(filter.projectId!)); // tasks.project_id = ?
    }                                                    // Конец фильтра проекта

    // Фильтр по исполнителю
    if (filter.assigneeId != null) {                     // Если задан исполнитель
      predicates.add(db.tasks.assigneeId.equals(filter.assigneeId!)); // tasks.assignee_id = ?
    }                                                    // Конец фильтра исполнителя

    // Фильтр по статусу
    if (filter.status != null) {                         // Если выбран статус задачи
      predicates.add(db.tasks.status.equals(filter.status!.name)); // tasks.status = ?
    }                                                    // Конец фильтра статуса

    // Фильтр по приоритету
    if (filter.priority != null) {                       // Если выбран приоритет
      predicates.add(db.tasks.priority.equals(filter.priority!.name)); // tasks.priority = ?
    }                                                    // Конец фильтра приоритета

    // Полнотекстовый поиск по названию и описанию задачи
    if (filter.searchQuery != null && filter.searchQuery!.trim().isNotEmpty) { // Если введен поисковый запрос
      final term = '%${filter.searchQuery!.trim()}%';    // Оборачиваем в подстановочные знаки % для LIKE
      predicates.add(                                    // Поиск совпадения в названии ИЛИ описании
          db.tasks.name.like(term) | db.tasks.description.like(term)); // name LIKE ? OR description LIKE ?
    }                                                    // Конец условия поиска

    if (predicates.isNotEmpty) {                         // Если есть предикаты фильтрации
      query.where(predicates.reduce((a, b) => a & b));   // Объединяем все условия через логическое И (AND)
    }                                                    // Конец where

    // Сортировка по дате создания или дедлайну
    final orderMode = filter.sortAscending               // Определение направления сортировки
        ? OrderingMode.asc                               // По возрастанию (ASC)
        : OrderingMode.desc;                             // По убыванию (DESC)

    if (filter.sortField == TaskSortField.deadline) {    // Сортировка по дедлайну
      query.orderBy([OrderingTerm(expression: db.tasks.deadline, mode: orderMode)]); // ORDER BY deadline
    } else {                                             // Сортировка по дате создания (по умолчанию)
      query.orderBy([OrderingTerm(expression: db.tasks.createdAt, mode: orderMode)]); // ORDER BY created_at
    }                                                    // Конец сортировки

    // Пагинация: ограничение выборки limit и offset
    query.limit(filter.limit, offset: filter.offset);    // LIMIT ? OFFSET ?

    return query;                                        // Возврат сформированного запроса
  }                                                      // Конец _buildTasksQuery

  // Разовое получение отфильтрованного списка задач
  Future<List<TaskWithDetails>> getTasks(TaskFilter filter) async { // Выполняет запрос к БД
    final rows = await _buildTasksQuery(filter).get();   // Выполнение SELECT запроса
    return rows.map(_mapRowToTaskWithDetails).toList();  // Преобразование строк в модели
  }                                                      // Завершение getTasks

  // Реактивный поток списка задач с учетом фильтра и пагинации
  Stream<List<TaskWithDetails>> watchTasks(TaskFilter filter) { // Реактивный стрим задач
    return _buildTasksQuery(filter).watch().map((rows) { // Подписка на изменения
      return rows.map(_mapRowToTaskWithDetails).toList(); // Преобразование данных
    });                                                  // Завершение map
  }                                                      // Конец watchTasks

  // Получение детальной информации о задаче по ID
  Future<TaskWithDetails?> getTaskById(int id) async {   // Поиск конкретной задачи по первичному ключу
    final query = db.select(db.tasks).join([             // JOIN с проектом и исполнителем
      innerJoin(db.projects, db.projects.id.equalsExp(db.tasks.projectId)), // Проект
      leftOuterJoin(db.users, db.users.id.equalsExp(db.tasks.assigneeId)), // Исполнитель
    ])..where(db.tasks.id.equals(id));                   // Поиск по id задачи

    final row = await query.getSingleOrNull();           // Получение одной записи
    if (row == null) return null;                        // Возврат null если не найдена
    return _mapRowToTaskWithDetails(row);                // Преобразование в обогащенную модель
  }                                                      // Завершение getTaskById

  // Маппинг сырой строки SQL в модель TaskWithDetails
  TaskWithDetails _mapRowToTaskWithDetails(TypedResult row) { // Преобразует строку объединения в сущность
    final task = row.readTable(db.tasks);                // Извлечение записи таблицы tasks
    final project = row.readTable(db.projects);          // Извлечение записи таблицы projects
    final user = row.readTableOrNull(db.users);          // Извлечение записи таблицы users (может быть null)
    return TaskWithDetails(                              // Создание доменной модели задачи
      task: task,                                        // Сама задача
      projectName: project.name,                         // Имя проекта
      assigneeName: user?.name,                          // Имя исполнителя (или null)
    );                                                   // Завершение создания
  }                                                      // Конец _mapRowToTaskWithDetails

  // ---------------------------------------------------------------------------
  // ИСТОРИЯ ИЗМЕНЕНИЙ ЗАДАЧ (TASK HISTORY, п. 2.4)
  // ---------------------------------------------------------------------------

  // Реактивный поток истории изменений задачи
  Stream<List<TaskHistoryWithUser>> watchTaskHistory(int taskId) { // Стрим аудита задачи
    final query = db.select(db.taskHistories).join([     // Объединение таблицы истории с пользователями
      leftOuterJoin(                                     // LEFT JOIN с таблицей users
        db.users,                                        // Таблица пользователей
        db.users.id.equalsExp(db.taskHistories.changedByUserId), // По ID изменившего пользователя
      ),                                                 // Завершение join
    ])                                                   // Завершение join
      ..where(db.taskHistories.taskId.equals(taskId))    // Фильтрация по текущей задаче
      ..orderBy([OrderingTerm.desc(db.taskHistories.id)]); // Новые события первыми

    return query.watch().map((rows) {                    // Подписка на поток записей
      return rows.map((row) {                            // Маппинг каждой записи истории
        final history = row.readTable(db.taskHistories); // Чтение записи истории
        final user = row.readTableOrNull(db.users);      // Чтение пользователя
        return TaskHistoryWithUser(                      // Формирование модели истории
          history: history,                              // Сущность истории
          userName: user?.name ?? 'Система',             // Имя пользователя или 'Система'
        );                                               // Завершение создания
      }).toList();                                       // Преобразование в список
    });                                                  // Завершение watch().map
  }                                                      // Конец watchTaskHistory

  // ---------------------------------------------------------------------------
  // КОММЕНТАРИИ К ЗАДАЧАМ (COMMENTS, п. 2.5)
  // ---------------------------------------------------------------------------

  // Добавление комментария к задаче
  Future<void> addComment({                              // Метод добавления комментария
    required int taskId,                                 // ID комментируемой задачи
    required int authorId,                               // ID автора комментария
    required String text,                                // Текст комментария
  }) async {                                             // Асинхронное тело добавления
    // Требование 5.4: Запретить добавление комментария к несуществующей задаче
    final task = await (db.select(db.tasks)              // Проверка существования задачи в БД
          ..where((tbl) => tbl.id.equals(taskId)))       // Поиск по taskId
        .getSingleOrNull();                              // Извлечение задачи
    if (task == null) {                                  // Если задача не существует
      throw CommentNonExistentTaskException();           // Выбрасываем исключение
    }                                                    // Конец проверки задачи

    final companion = CommentsCompanion.insert(          // Создание Companion для комментария
      content: text.trim(),                              // Текст комментария
      authorId: authorId,                                // Автор
      taskId: taskId,                                    // Задача
    );                                                   // Завершение companion

    await db.into(db.comments).insert(companion);        // Вставка комментария в SQLite
  }                                                      // Завершение addComment

  // Удаление комментария с проверкой авторства (п. 2.5: Удалять комментарий может только его автор)
  Future<void> deleteComment({                           // Метод безопасного удаления комментария
    required int commentId,                              // Идентификатор комментария
    required int currentUserId,                          // ID текущего пользователя, запросившего удаление
  }) async {                                             // Асинхронное тело удаления комментария
    final comment = await (db.select(db.comments)        // Поиск комментария в БД
          ..where((tbl) => tbl.id.equals(commentId)))    // По первичному ключу
        .getSingleOrNull();                              // Извлечение комментария
    if (comment == null) return;                         // Если комментарий не найден, выходим

    // Проверка авторства: удалять разрешено исключительно автору комментария
    if (comment.authorId != currentUserId) {             // Сравнение автора с текущим пользователем
      throw UnauthorizedCommentDeleteException();        // Выбрасываем исключение нарушения прав
    }                                                    // Конец проверки авторства

    await (db.delete(db.comments)..where((tbl) => tbl.id.equals(commentId))).go(); // Удаление записи
  }                                                      // Завершение deleteComment

  // Реактивный поток комментариев к конкретной задаче с именами авторов
  Stream<List<CommentWithAuthor>> watchCommentsForTask(int taskId) { // Стрим комментариев задачи
    final query = db.select(db.comments).join([          // Объединение комментариев с таблицей users
      innerJoin(                                         // INNER JOIN с пользователями
        db.users,                                        // Таблица users
        db.users.id.equalsExp(db.comments.authorId),     // comments.author_id = users.id
      ),                                                 // Завершение innerJoin
    ])                                                   // Завершение join
      ..where(db.comments.taskId.equals(taskId))         // Фильтр по ID задачи
      ..orderBy([OrderingTerm.asc(db.comments.createdAt)]); // Сортировка по времени от старых к новым

    return query.watch().map((rows) {                    // Подписка на стрим строк
      return rows.map((row) {                            // Маппинг строк в объекты
        final comment = row.readTable(db.comments);      // Сущность комментария
        final author = row.readTable(db.users);          // Сущность автора
        return CommentWithAuthor(                        // Сводная модель комментария
          comment: comment,                              // Запись комментария
          authorName: author.name,                       // Имя автора
          authorEmail: author.email,                     // Email автора
        );                                               // Завершение создания модели
      }).toList();                                       // Преобразование в список
    });                                                  // Завершение watch().map
  }                                                      // Конец watchCommentsForTask

  // ---------------------------------------------------------------------------
  // ВЛОЖЕНИЯ К ЗАДАЧАМ (ATTACHMENTS, п. 2.6)
  // ---------------------------------------------------------------------------

  // Добавление пути к файлу-вложению в базу данных
  Future<void> addAttachment({                           // Прикрепление файла к задаче
    required int taskId,                                 // Идентификатор задачи
    required String fileName,                            // Имя файла (например, 'document.pdf')
    required String filePath,                            // Локальный путь к файлу на диске
  }) async {                                             // Асинхронное тело добавления вложения
    final companion = AttachmentsCompanion.insert(       // Companion для таблицы attachments
      fileName: fileName.trim(),                         // Имя файла
      filePath: filePath.trim(),                         // Локальный путь к файлу
      taskId: taskId,                                    // Связанная задача
    );                                                   // Завершение companion

    await db.into(db.attachments).insert(companion);     // Вставка вложения в SQLite
  }                                                      // Завершение addAttachment

  // Удаление вложения из базы данных
  Future<void> deleteAttachment(int attachmentId) async { // Удаление файла из списка вложений
    await (db.delete(db.attachments)..where((tbl) => tbl.id.equals(attachmentId))).go(); // Удаление
  }                                                      // Завершение deleteAttachment

  // Реактивный поток списка вложений для задачи
  Stream<List<AttachmentEntry>> watchAttachmentsForTask(int taskId) { // Стрим файлов задачи
    final query = db.select(db.attachments)              // Выборка из таблицы attachments
      ..where((tbl) => tbl.taskId.equals(taskId))        // Фильтр по ID задачи
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]); // Свежие вложения первыми
    return query.watch();                                // Реактивная подписка watch()
  }                                                      // Конец watchAttachmentsForTask

  // ---------------------------------------------------------------------------
  // ВНУТРЕННИЕ МЕТОДЫ ВАЛИДАЦИИ И БИЗНЕС-ОГРАНИЧЕНИЙ
  // ---------------------------------------------------------------------------

  // Проверка что пользователь включен в проектную команду
  Future<void> _validateAssigneeInProject({              // Валидирует членство исполнителя в проекте
    required int projectId,                              // ID проекта
    required int userId,                                 // ID пользователя
  }) async {                                             // Асинхронное тело проверки
    final member = await (db.select(db.projectMembers)   // Поиск записи в таблице project_members
          ..where((tbl) =>                               // Условие соответствия пары ID
              tbl.projectId.equals(projectId) &          // Проект
              tbl.userId.equals(userId)))                // Пользователь
        .getSingleOrNull();                              // Извлечение записи
    if (member == null) {                                // Если пользователь не состоит в проекте
      throw AssigneeNotInProjectException();             // Выбрасываем исключение недопустимого исполнителя
    }                                                    // Конец проверки
  }                                                      // Конец _validateAssigneeInProject

  // Проверка лимита: максимум 3 незавершенные задачи у исполнителя с таким же дедлайном (п. 5.3)
  Future<void> _validateAssigneeDeadlineLimit({          // Проверяет загруженность исполнителя
    required int assigneeId,                             // Идентификатор исполнителя
    required DateTime deadline,                          // Проверяемая дата дедлайна
    int? excludeTaskId,                                  // ID текущей задачи для исключения при редактировании
  }) async {                                             // Асинхронное тело валидации лимита
    final startOfDay = DateTime(deadline.year, deadline.month, deadline.day); // Начало суток
    final endOfDay = startOfDay.add(const Duration(days: 1)); // Начало следующих суток

    // Запрос к SQLite для подсчета активных незавершенных задач исполнителя в эти сутки
    final query = db.select(db.tasks)                    // Выборка из таблицы tasks
      ..where((tbl) =>                                   // Условия отбора
          tbl.assigneeId.equals(assigneeId) &            // Тот же исполнитель
          tbl.deletedAt.isNull() &                       // Не удалена
          tbl.status.isIn([TaskStatus.todo.name, TaskStatus.inProgress.name]) & // Незавершенная
          tbl.deadline.isBiggerOrEqualValue(startOfDay) & // От 00:00:00
          tbl.deadline.isSmallerThanValue(endOfDay) &     // До 23:59:59
          (excludeTaskId != null ? tbl.id.isNotValue(excludeTaskId) : const Constant(true))); // Исключение текущей

    final activeTasks = await query.get();               // Получение активных задач на дату
    if (activeTasks.length >= 3) {                       // Если уже 3 задачи
      throw AssigneeTaskLimitExceededException();        // Выбрасываем исключение превышения лимита
    }                                                    // Конец проверки
  }                                                      // Конец _validateAssigneeDeadlineLimit
}                                                        // Конец класса TaskRepository

