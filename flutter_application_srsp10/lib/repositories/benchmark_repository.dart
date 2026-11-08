import 'package:drift/drift.dart';                           // Средства пакетных вставок Drift (batch)
import '../database/app_database.dart';                  // Основной класс базы данных Drift
import '../models/project_role.dart';                    // Перечисление ролей проекта
import '../models/project_status.dart';                  // Перечисление статусов проекта
import '../models/task_priority.dart';                   // Перечисление приоритетов задач
import '../models/task_status.dart';                     // Перечисление статусов задач

// Результат сравнительного замера производительности SQL-запросов
class BenchmarkResult {                                  // Содержит метрики времени выполнения с/без индексов
  final int totalUsersCount;                             // Количество пользователей в базе
  final int totalProjectsCount;                          // Количество проектов в базе
  final int totalTasksCount;                             // Количество задач в базе
  final int searchWithIndexMs;                           // Время поиска и фильтрации С ИНДЕКСАМИ (мс)
  final int searchWithoutIndexMs;                        // Время поиска и фильтрации БЕЗ ИНДЕКСОВ (мс)
  final int sortWithIndexMs;                             // Время сортировки и пагинации С ИНДЕКСАМИ (мс)
  final int sortWithoutIndexMs;                          // Время сортировки и пагинации БЕЗ ИНДЕКСОВ (мс)

  const BenchmarkResult({                                // Конструктор результатов бенчмарка
    required this.totalUsersCount,                       // Число пользователей
    required this.totalProjectsCount,                    // Число проектов
    required this.totalTasksCount,                       // Число задач
    required this.searchWithIndexMs,                     // Поиск с индексом
    required this.searchWithoutIndexMs,                  // Поиск без индекса
    required this.sortWithIndexMs,                       // Сортировка с индексом
    required this.sortWithoutIndexMs,                    // Сортировка без индекса
  });                                                    // Завершение конструктора
}                                                        // Конец класса BenchmarkResult

// Репозиторий для стресс-тестирования базы данных (1 000 пользователей, 100 проектов, 10 000 задач)
class BenchmarkRepository {                              // Класс нагрузочного тестирования SQLite
  final AppDatabase db;                                  // Ссылка на базу данных Drift

  BenchmarkRepository(this.db);                          // Внедрение зависимости через конструктор

  // Генерация и пакетная вставка тестовых данных: 1000 пользователей, 100 проектов, 10000 задач
  Future<void> seedLargeDataset({                        // Метод генерации стресс-нагрузки
    void Function(String message, double progress)? onProgress, // Коллбэк прогресса для UI
  }) async {                                             // Асинхронное тело генерации данных
    final baseDate = DateTime.now();                     // Опорная дата для генерации дедлайнов

    // 1. Генерация 1 000 пользователей
    onProgress?.call('Генерация 1 000 пользователей...', 0.1); // Уведомление UI
    await db.batch((batch) {                             // Пакетная вставка в одной SQLite транзакции
      final List<UsersCompanion> userList = [];          // Список компаньонов пользователей
      for (var i = 1; i <= 1000; i++) {                  // Цикл генерации 1 000 записей
        userList.add(UsersCompanion.insert(              // Добавление пользователя в пакет
          name: 'Тестовый Пользователь $i',              // Имя
          email: 'benchmark.user.$i@taskflow.dev',       // Уникальный email
          registrationDate: Value(                       // Дата регистрации
            baseDate.subtract(Duration(days: i % 365)),  // В пределах последнего года
          ),                                             // Завершение Value
        ));                                              // Завершение add
      }                                                  // Конец цикла
      batch.insertAll(db.users, userList);               // Выполнение высокоскоростной пакетной вставки
    });                                                  // Завершение batch пользователей

    // 2. Генерация 100 проектов и распределение участников
    onProgress?.call('Генерация 100 проектов и связей...', 0.3); // Уведомление UI
    final List<int> projectIds = [];                     // Список сгенерированных ID проектов
    for (var i = 1; i <= 100; i++) {                    // Создание 100 проектов
      final pId = await db.into(db.projects).insert(     // Вставка проекта
            ProjectsCompanion.insert(                    // Companion проекта
              name: 'Нагрузочный Проект #$i',            // Название проекта
              description: 'Стресс-тестирование производительности SQLite таблицы задач #$i', // Описание
              status: ProjectStatus.values[i % 3],       // Ротация статусов
            ),                                           // Завершение companion
          );                                             // Завершение insert
      projectIds.add(pId);                               // Сохранение ID
    }                                                    // Конец цикла проектов

    // Добавление участников в проекты (по 10 участников на проект)
    await db.batch((batch) {                             // Пакетная привязка участников
      final List<ProjectMembersCompanion> members = [];  // Список участников
      for (final pId in projectIds) {                    // Итерация по проектам
        for (var u = 1; u <= 10; u++) {                  // 10 пользователей в каждом проекте
          final userId = ((pId * 7 + u) % 1000) + 1;     // Детерминированный ID пользователя от 1 до 1000
          members.add(ProjectMembersCompanion.insert(    // Добавление участника
            projectId: pId,                              // Проект
            userId: userId,                              // Пользователь
            role: u == 1 ? ProjectRole.owner : ProjectRole.member, // Первый — владелец
          ));                                            // Завершение add
        }                                                // Конец цикла пользователей
      }                                                  // Конец цикла проектов
      batch.insertAll(                                   // Пакетная вставка участников
        db.projectMembers,                               // Таблица project_members
        members,                                         // Список записей
        mode: InsertMode.insertOrIgnore,                 // Игнорировать дубликаты при совпадении ключа
      );                                                 // Завершение insertAll
    });                                                  // Завершение batch участников

    // 3. Пакетная генерация 10 000 задач (пакетами по 2 000 для стабильности памяти)
    onProgress?.call('Генерация 10 000 задач в SQLite...', 0.5); // Уведомление UI
    const totalTasks = 10000;                            // Общий объем задач для требования 4.4
    const chunkSize = 2000;                              // Размер одного пакета вставки

    for (var chunk = 0; chunk < totalTasks; chunk += chunkSize) { // Итерация по чанкам
      await db.batch((batch) {                           // Пакетная вставка чанка
        final List<TasksCompanion> tasksList = [];       // Список задач чанка
        for (var i = 1; i <= chunkSize; i++) {           // Генерация порции задач
          final taskNum = chunk + i;                     // Сквозной номер задачи
          final pId = projectIds[(taskNum % projectIds.length)]; // Привязка к проекту
          final assigneeId = ((pId * 7 + (taskNum % 10) + 1) % 1000) + 1; // Привязка к участнику проекта
          final status = TaskStatus.values[taskNum % TaskStatus.values.length]; // Ротация статусов
          final priority = TaskPriority.values[taskNum % TaskPriority.values.length]; // Ротация приоритетов
          final deadline = baseDate.add(Duration(days: (taskNum % 60) - 20)); // Разброс дедлайнов

          tasksList.add(TasksCompanion.insert(           // Добавление задачи в чанк
            name: 'Стресс-задача №$taskNum: Оптимизация Drift', // Название
            description: 'Подробное описание задачи №$taskNum для тестирования LIKE и пагинации', // Описание
            projectId: pId,                              // Проект
            assigneeId: Value(assigneeId),               // Исполнитель
            priority: Value(priority),                   // Приоритет
            status: Value(status),                       // Статус
            deadline: deadline,                          // Дедлайн
            createdAt: Value(baseDate.subtract(Duration(hours: taskNum % 500))), // Дата создания
          ));                                            // Завершение добавления
        }                                                // Конец цикла чанка
        batch.insertAll(db.tasks, tasksList);            // Вставка 2 000 задач за один SQL-запрос
      });                                                // Конец batch чанка
      final currentProgress = 0.5 + ((chunk + chunkSize) / totalTasks) * 0.4; // Расчет прогресса
      onProgress?.call('Загружено ${chunk + chunkSize} из $totalTasks задач...', currentProgress); // UI
    }                                                    // Конец цикла чанков

    onProgress?.call('Генерация данных успешно завершена!', 1.0); // Завершение процесса
  }                                                      // Конец seedLargeDataset

  // Выполнение сравнительного тестирования производительности с индексами и без них (п. 4.4)
  Future<BenchmarkResult> runBenchmarkComparison() async { // Замеряет скорость запросов в мс
    // 1. Получаем текущее количество записей
    final usersCountRow = await db.customSelect('SELECT COUNT(*) AS c FROM users;').getSingle(); // Пользователи
    final projectsCountRow = await db.customSelect('SELECT COUNT(*) AS c FROM projects;').getSingle(); // Проекты
    final tasksCountRow = await db.customSelect('SELECT COUNT(*) AS c FROM tasks;').getSingle(); // Задачи

    final usersCount = usersCountRow.read<int>('c');     // Число пользователей
    final projectsCount = projectsCountRow.read<int>('c');// Число проектов
    final tasksCount = tasksCountRow.read<int>('c');     // Число задач

    // Гарантируем наличие индексов перед первым замером
    await db.restoreBenchmarkIndices();                  // Восстановление индексов

    // Замер 1: Поиск и фильтрация С ИНДЕКСАМИ
    final sw1 = Stopwatch()..start();                    // Запуск таймера
    for (var i = 0; i < 5; i++) {                        // 5 повторений для усреднения
      await db.customSelect(                             // Сложный запрос с фильтрами по статусу, приоритету и проекту
        '''
        SELECT * FROM tasks 
        WHERE project_id = 5 
          AND status = 'inProgress' 
          AND priority = 'high' 
          AND deleted_at IS NULL
        LIMIT 50 OFFSET 0;
        ''',                                             // Запрос использует составной или точечный индекс
      ).get();                                           // Выполнение
    }                                                    // Конец цикла
    sw1.stop();                                          // Остановка таймера
    final searchWithIndexMs = sw1.elapsedMilliseconds ~/ 5; // Среднее время в мс

    // Замер 2: Сортировка по дедлайну и пагинация С ИНДЕКСАМИ
    final sw2 = Stopwatch()..start();                    // Запуск таймера
    for (var i = 0; i < 5; i++) {                        // 5 повторений
      await db.customSelect(                             // Сортировка по индексированному полю deadline
        '''
        SELECT * FROM tasks 
        WHERE deleted_at IS NULL 
        ORDER BY deadline ASC 
        LIMIT 50 OFFSET 100;
        ''',                                             // Использует tasks_deadline_idx
      ).get();                                           // Выполнение
    }                                                    // Конец цикла
    sw2.stop();                                          // Остановка таймера
    final sortWithIndexMs = sw2.elapsedMilliseconds ~/ 5; // Среднее время в мс

    // 2. Удаляем оптимизирующие индексы для проверки скорости БЕЗ ИНДЕКСОВ
    await db.dropBenchmarkIndices();                     // Сброс индексов в SQLite

    // Замер 3: Поиск и фильтрация БЕЗ ИНДЕКСОВ (полное сканирование таблицы - Full Table Scan)
    final sw3 = Stopwatch()..start();                    // Запуск таймера
    for (var i = 0; i < 5; i++) {                        // 5 повторений
      await db.customSelect(                             // Тот же запрос, но SQLite выполняет полный перебор
        '''
        SELECT * FROM tasks 
        WHERE project_id = 5 
          AND status = 'inProgress' 
          AND priority = 'high' 
          AND deleted_at IS NULL
        LIMIT 50 OFFSET 0;
        ''',                                             // Full Scan
      ).get();                                           // Выполнение
    }                                                    // Конец цикла
    sw3.stop();                                          // Остановка таймера
    final searchWithoutIndexMs = sw3.elapsedMilliseconds ~/ 5; // Среднее время в мс

    // Замер 4: Сортировка БЕЗ ИНДЕКСОВ (требует сортировку всех записей в оперативной памяти SQLite B-Tree)
    final sw4 = Stopwatch()..start();                    // Запуск таймера
    for (var i = 0; i < 5; i++) {                        // 5 повторений
      await db.customSelect(                             // Тот же запрос с сортировкой
        '''
        SELECT * FROM tasks 
        WHERE deleted_at IS NULL 
        ORDER BY deadline ASC 
        LIMIT 50 OFFSET 100;
        ''',                                             // Temp B-Tree sort
      ).get();                                           // Выполнение
    }                                                    // Конец цикла
    sw4.stop();                                          // Остановка таймера
    final sortWithoutIndexMs = sw4.elapsedMilliseconds ~/ 5; // Среднее время в мс

    // 3. Обязательно восстанавливаем индексы для нормальной работы приложения
    await db.restoreBenchmarkIndices();                  // Восстановление всех индексов

    return BenchmarkResult(                              // Возврат сравнительных результатов
      totalUsersCount: usersCount,                       // Всего пользователей
      totalProjectsCount: projectsCount,                 // Всего проектов
      totalTasksCount: tasksCount,                       // Всего задач
      searchWithIndexMs: searchWithIndexMs,               // Поиск с индексом
      searchWithoutIndexMs: searchWithoutIndexMs,        // Поиск без индекса
      sortWithIndexMs: sortWithIndexMs,                  // Сортировка с индексом
      sortWithoutIndexMs: sortWithoutIndexMs,            // Сортировка без индекса
    );                                                   // Завершение создания
  }                                                      // Конец runBenchmarkComparison
}                                                        // Конец класса BenchmarkRepository

