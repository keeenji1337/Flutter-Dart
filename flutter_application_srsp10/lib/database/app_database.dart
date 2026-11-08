import 'package:drift/drift.dart';                           // Основные абстракции и аннотации Drift
import '../models/dashboard_stats.dart';                  // Модели аналитики дашборда
import '../models/project_role.dart';                    // Перечисление ролей проекта
import '../models/project_status.dart';                  // Перечисление статусов проекта
import '../models/task_priority.dart';                   // Перечисление приоритетов задач
import '../models/task_status.dart';                     // Перечисление статусов задач
import 'connection/native.dart'                          // Импорт нативного метода подключения
    if (dart.library.html) 'connection/unsupported.dart'; // Заглушка для неподдерживаемых платформ
import 'tables.dart';                                    // Определение таблиц базы данных Drift

part 'app_database.g.dart';                              // Подключение сгенерированного файла Drift

// Главный класс базы данных Drift для управления SQLite базой данных TaskFlow
@DriftDatabase(                                          // Аннотация Drift со списком всех используемых таблиц
  tables: [                                              // Регистрация 7 таблиц приложения
    Users,                                               // Таблица пользователей
    Projects,                                            // Таблица проектов
    ProjectMembers,                                      // Таблица участников проектов (M:M)
    Tasks,                                               // Таблица задач
    Comments,                                            // Таблица комментариев к задачам
    Attachments,                                         // Таблица путей к вложениям
    TaskHistories,                                       // Таблица журнала изменений задач
  ],                                                     // Конец списка таблиц
)                                                        // Завершение аннотации DriftDatabase
class AppDatabase extends _$AppDatabase {                // Базовый класс генерируется кодогенератором Drift
  // Основной конструктор: подключается к файловой SQLite базе данных
  AppDatabase() : super(openConnection());               // Инициализация с ленивым фоновым подключением

  // Конструктор для модульных и интеграционных тестов с передачей QueryExecutor (in-memory)
  AppDatabase.forTesting(super.e);                       // Позволяет запускать тесты в оперативной памяти

  @override                                              // Версия схемы базы данных
  int get schemaVersion => 2;                            // Версия 2: добавлено поле priority со значением medium

  @override                                              // Настройка стратегии миграций и инициализации схемы
  MigrationStrategy get migration {                      // Описание жизненного цикла схемы БД
    return MigrationStrategy(                            // Экземпляр стратегии миграций Drift
      onCreate: (Migrator m) async {                     // Вызывается при первом создании БД с нуля
        await m.createAll();                             // Создаем все 7 таблиц приложения
        await _createAllIndices();                       // Создаем оптимизирующие индексы для быстрого поиска
      },                                                 // Конец onCreate
      onUpgrade: (Migrator m, int from, int to) async {  // Вызывается при обновлении версии схемы
        if (from < 2) {                                  // Миграция со схемы v1 на схему v2
          // В версии 1 поле priority отсутствовало, добавляем его в таблицу tasks
          await m.addColumn(tasks, tasks.priority);      // Добавление новой колонки priority
          // Заполняем существующие задачи дефолтным приоритетом 'medium'
          await customStatement(                         // Выполнение прямого SQL для сохранения целостности
            "UPDATE tasks SET priority = 'medium' WHERE priority IS NULL;", // Обновление старых записей
          );                                             // Завершение customStatement
          await _createAllIndices();                     // Создаем индексы при переходе на новую версию
        }                                                // Конец проверки from < 2
      },                                                 // Конец onUpgrade
      beforeOpen: (OpeningDetails details) async {       // Выполняется перед каждым открытием соединения
        // Обязательно активируем каскадное удаление и внешние ключи в SQLite движке
        await customStatement('PRAGMA foreign_keys = ON;'); // Включение поддержки Foreign Keys в SQLite
      },                                                 // Конец beforeOpen
    );                                                   // Завершение MigrationStrategy
  }                                                      // Конец get migration

  // Создание всех оптимизирующих B-Tree индексов для ускорения поиска и фильтрации
  Future<void> _createAllIndices() async {               // Создает набор индексов в SQLite
    await customStatement(                               // Индекс по проекту задачи
      'CREATE INDEX IF NOT EXISTS tasks_project_idx ON tasks(project_id);', // Ускоряет выборку задач проекта
    );                                                   // Завершение customStatement
    await customStatement(                               // Индекс по исполнителю задачи
      'CREATE INDEX IF NOT EXISTS tasks_assignee_idx ON tasks(assignee_id);', // Ускоряет выборку задач исполнителя
    );                                                   // Завершение customStatement
    await customStatement(                               // Индекс по статусу задачи
      'CREATE INDEX IF NOT EXISTS tasks_status_idx ON tasks(status);', // Оптимизирует фильтры по статусу
    );                                                   // Завершение customStatement
    await customStatement(                               // Индекс по приоритету задачи
      'CREATE INDEX IF NOT EXISTS tasks_priority_idx ON tasks(priority);', // Оптимизирует фильтрацию по приоритету
    );                                                   // Завершение customStatement
    await customStatement(                               // Индекс по дедлайну задачи
      'CREATE INDEX IF NOT EXISTS tasks_deadline_idx ON tasks(deadline);', // Оптимизирует сортировку по срокам
    );                                                   // Завершение customStatement
    await customStatement(                               // Индекс по признаку корзины (soft delete)
      'CREATE INDEX IF NOT EXISTS tasks_deleted_at_idx ON tasks(deleted_at);', // Исключает удаленные задачи мгновенно
    );                                                   // Завершение customStatement
    await customStatement(                               // Индекс истории изменений задачи
      'CREATE INDEX IF NOT EXISTS task_histories_task_idx ON task_histories(task_id);', // Быстрый доступ к аудиту
    );                                                   // Завершение customStatement
    await customStatement(                               // Индекс комментариев к задаче
      'CREATE INDEX IF NOT EXISTS comments_task_idx ON comments(task_id);', // Быстрая выборка комментариев
    );                                                   // Завершение customStatement
    await customStatement(                               // Индекс вложений задачи
      'CREATE INDEX IF NOT EXISTS attachments_task_idx ON attachments(task_id);', // Быстрая загрузка файлов задачи
    );                                                   // Завершение customStatement
  }                                                      // Конец _createAllIndices

  // Удаление индексов для проведения сравнительного нагрузочного тестирования производительности
  Future<void> dropBenchmarkIndices() async {            // Удаляет индексы для замера скорости без них
    await customStatement('DROP INDEX IF EXISTS tasks_project_idx;');     // Удаление индекса проекта
    await customStatement('DROP INDEX IF EXISTS tasks_assignee_idx;');    // Удаление индекса исполнителя
    await customStatement('DROP INDEX IF EXISTS tasks_status_idx;');      // Удаление индекса статуса
    await customStatement('DROP INDEX IF EXISTS tasks_priority_idx;');    // Удаление индекса приоритета
    await customStatement('DROP INDEX IF EXISTS tasks_deadline_idx;');    // Удаление индекса дедлайна
    await customStatement('DROP INDEX IF EXISTS tasks_deleted_at_idx;');  // Удаление индекса soft delete
  }                                                      // Конец dropBenchmarkIndices

  // Восстановление индексов после завершения теста производительности
  Future<void> restoreBenchmarkIndices() async {         // Восстанавливает индексы в базе данных
    await _createAllIndices();                           // Повторный вызов создания всех индексов
  }                                                      // Конец restoreBenchmarkIndices

  // ---------------------------------------------------------------------------
  // SQL-МЕТОДЫ ДЛЯ ПАНЕЛИ СТАТИСТИКИ (DASHBOARD)
  // Расчет метрик производится строго прямыми SQL-запросами в соответствии с п. 2.7
  // ---------------------------------------------------------------------------

  // Получение полной аналитической сводки дашборда прямыми SQL-запросами к SQLite
  Future<DashboardStats> getDashboardStatistics() async { // Асинхронный расчет всех показателей дашборда
    final nowIso = DateTime.now().toIso8601String();     // Текущее время в ISO для сравнения с дедлайном

    // 1. Общее количество проектов в SQLite
    final projectCountRow = await customSelect(          // SQL-запрос подсчета проектов
      'SELECT COUNT(*) AS total FROM projects;',         // Подсчет всех строк в таблице projects
      readsFrom: {projects},                             // Отслеживание изменений таблицы projects
    ).getSingle();                                       // Получение единственной результирующей строки
    final totalProjects = projectCountRow.read<int>('total'); // Извлечение числа проектов

    // 2. Метрики по активным задачам (не находящимся в корзине soft delete)
    final taskMetricsRow = await customSelect(           // Агрегирующий SQL-запрос по статусам задач
      '''
      SELECT 
        COUNT(*) AS total,
        SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) AS done_count,
        SUM(CASE WHEN status IN ('todo', 'inProgress') THEN 1 ELSE 0 END) AS incomplete_count,
        SUM(CASE WHEN status NOT IN ('done', 'cancelled') AND deadline < ? THEN 1 ELSE 0 END) AS overdue_count
      FROM tasks
      WHERE deleted_at IS NULL;
      ''',                                               // Запрос с условиями агрегации
      variables: [Variable.withString(nowIso)],          // Передача текущей даты в качестве параметра
      readsFrom: {tasks},                                // Реактивная зависимость от таблицы tasks
    ).getSingle();                                       // Получение результата агрегации
    final totalTasks = taskMetricsRow.read<int>('total'); // Общее количество активных задач
    final completedTasks = taskMetricsRow.read<int?>('done_count') ?? 0; // Количество выполненных задач
    final incompleteTasks = taskMetricsRow.read<int?>('incomplete_count') ?? 0; // Число активных задач в работе
    final overdueTasks = taskMetricsRow.read<int?>('overdue_count') ?? 0; // Число просроченных дедлайнов

    // 3. Распределение задач по уровням приоритета (GROUP BY priority)
    final priorityRows = await customSelect(             // SQL-группировка задач по приоритетам
      '''
      SELECT priority, COUNT(*) AS count
      FROM tasks
      WHERE deleted_at IS NULL
      GROUP BY priority;
      ''',                                               // Запрос группировки
      readsFrom: {tasks},                                // Зависимость от таблицы tasks
    ).get();                                             // Получение списка строк

    final Map<TaskPriority, int> tasksByPriority = {     // Инициализация карты приоритетов
      for (final p in TaskPriority.values) p: 0,         // Заполняем нулями все доступные приоритеты
    };                                                   // Завершение инициализации карты
    for (final row in priorityRows) {                    // Итерация по сгруппированным записям
      final pName = row.read<String>('priority');        // Считывание строкового ключа приоритета
      final count = row.read<int>('count');              // Считывание количества задач
      for (final p in TaskPriority.values) {             // Поиск соответствующего enum
        if (p.name == pName) {                           // Сравнение имени перечисления
          tasksByPriority[p] = count;                    // Присвоение фактического количества
        }                                                // Конец if
      }                                                  // Конец for enum
    }                                                    // Конец for row

    // 4. Распределение задач по каждому исполнителю (LEFT JOIN с users и GROUP BY)
    final assigneeRows = await customSelect(             // SQL-группировка задач по исполнителям
      '''
      SELECT 
        u.id AS user_id,
        COALESCE(u.name, 'Без исполнителя') AS user_name,
        COUNT(t.id) AS task_count
      FROM tasks t
      LEFT JOIN users u ON t.assignee_id = u.id
      WHERE t.deleted_at IS NULL
      GROUP BY t.assignee_id, u.name
      ORDER BY task_count DESC;
      ''',                                               // Запрос подсчета задач на каждого человека
      readsFrom: {tasks, users},                         // Зависимость от tasks и users
    ).get();                                             // Получение списка распределения

    final tasksByAssignee = assigneeRows.map((row) {     // Преобразование строк SQL в модели DTO
      return AssigneeTaskCount(                          // Создание экземпляра AssigneeTaskCount
        userId: row.read<int?>('user_id'),               // ID пользователя (null если не назначен)
        userName: row.read<String>('user_name'),         // Имя пользователя или заглушка
        taskCount: row.read<int>('task_count'),          // Количество задач на исполнителе
      );                                                 // Завершение создания
    }).toList();                                         // Преобразование в список

    // 5. Процент выполнения каждого проекта (LEFT JOIN с tasks и расчет процента)
    final progressRows = await customSelect(             // SQL-расчет процента прогресса проектов
      '''
      SELECT 
        p.id AS project_id,
        p.name AS project_name,
        COUNT(t.id) AS total_tasks,
        SUM(CASE WHEN t.status = 'done' THEN 1 ELSE 0 END) AS completed_tasks
      FROM projects p
      LEFT JOIN tasks t ON t.project_id = p.id AND t.deleted_at IS NULL
      GROUP BY p.id, p.name
      ORDER BY p.name ASC;
      ''',                                               // Запрос прогресса по каждому проекту
      readsFrom: {projects, tasks},                      // Зависимость от проектов и задач
    ).get();                                             // Выборка строк

    final projectProgressList = progressRows.map((row) { // Преобразование строк в объекты прогресса
      final pId = row.read<int>('project_id');           // ID проекта
      final pName = row.read<String>('project_name');    // Название проекта
      final pTotal = row.read<int>('total_tasks');       // Всего активных задач в проекте
      final pCompleted =                                 // Количество выполненных задач
          row.read<int?>('completed_tasks') ?? 0;        // 0 если задач еще нет
      final percentage = pTotal == 0                     // Расчет процента выполнения
          ? 0.0                                          // 0% если нет задач в проекте
          : (pCompleted / pTotal) * 100.0;               // Формула: (завершено / всего) * 100%
      return ProjectProgress(                            // Создание модели прогресса проекта
        projectId: pId,                                  // Присвоение ID проекта
        projectName: pName,                              // Присвоение названия проекта
        totalTasks: pTotal,                              // Присвоение общего числа задач
        completedTasks: pCompleted,                      // Присвоение числа выполненных задач
        completionPercentage: percentage,                // Присвоение вычисленного процента
      );                                                 // Завершение создания модели
    }).toList();                                         // Преобразование в итоговый список

    return DashboardStats(                               // Возврат собранного объекта аналитики
      totalProjects: totalProjects,                      // Число проектов
      totalTasks: totalTasks,                            // Число задач
      completedTasks: completedTasks,                    // Число выполненных
      incompleteTasks: incompleteTasks,                  // Число незавершенных
      overdueTasks: overdueTasks,                        // Число просроченных
      tasksByPriority: tasksByPriority,                  // Карта распределения по приоритетам
      tasksByAssignee: tasksByAssignee,                  // Распределение по исполнителям
      projectProgressList: projectProgressList,          // Прогресс по каждому проекту
    );                                                   // Завершение формирования дашборда
  }                                                      // Конец getDashboardStatistics

  // Реактивный стрим аналитики дашборда с помощью watch()
  Stream<DashboardStats> watchDashboardStatistics() {    // Обеспечивает мгновенное реактивное обновление UI
    // Создаем стрим-триггер при любых изменениях в таблицах проектов или задач
    final triggerQuery = customSelect(                   // Запрос-триггер для подписки на обновления
      'SELECT (SELECT COUNT(*) FROM projects) + (SELECT COUNT(*) FROM tasks) AS change_marker;', // Маркер
      readsFrom: {projects, tasks, users},               // Следим за проектами, задачами и пользователями
    );                                                   // Завершение customSelect
    return triggerQuery.watch().asyncMap((_) async {     // При изменении пересчитываем дашборд
      return await getDashboardStatistics();             // Возврат свежих вычисленных метрик
    });                                                  // Завершение asyncMap
  }                                                      // Конец watchDashboardStatistics
}                                                        // Конец класса AppDatabase

