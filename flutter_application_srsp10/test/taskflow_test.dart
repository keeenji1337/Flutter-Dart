import 'package:drift/native.dart';                          // In-memory NativeDatabase для мгновенного выполнения тестов
import 'package:flutter_test/flutter_test.dart';               // Фреймворк модульного тестирования Flutter
import 'package:sqlite3/sqlite3.dart' as sql;               // Прямой доступ к sqlite3 для точного тестирования схемы v1
import 'package:flutter_application_srsp10/core/errors/exceptions.dart'; // Кастомные бизнес-исключения
import 'package:flutter_application_srsp10/database/app_database.dart';   // Drift база данных
import 'package:flutter_application_srsp10/models/project_role.dart';     // Роли участников проекта
import 'package:flutter_application_srsp10/models/project_status.dart';   // Статусы проектов
import 'package:flutter_application_srsp10/models/task_filter.dart';      // Фильтры задач
import 'package:flutter_application_srsp10/models/task_priority.dart';    // Приоритеты задач
import 'package:flutter_application_srsp10/models/task_status.dart';      // Статусы задач
import 'package:flutter_application_srsp10/repositories/dashboard_repository.dart'; // Репозиторий аналитики
import 'package:flutter_application_srsp10/repositories/project_repository.dart';   // Репозиторий проектов
import 'package:flutter_application_srsp10/repositories/task_repository.dart';      // Репозиторий задач
import 'package:flutter_application_srsp10/repositories/user_repository.dart';      // Репозиторий пользователей

void main() {                                            // Главная точка запуска набора тестов
  late AppDatabase db;                                   // Экземпляр базы данных в памяти
  late UserRepository userRepo;                          // Репозиторий пользователей
  late ProjectRepository projectRepo;                    // Репозиторий проектов
  late TaskRepository taskRepo;                          // Репозиторий задач
  late DashboardRepository dashboardRepo;                // Репозиторий аналитики

  setUp(() {                                             // Выполняется перед каждым тестом
    db = AppDatabase.forTesting(NativeDatabase.memory()); // Открытие изолированной SQLite БД в оперативной памяти
    userRepo = UserRepository(db);                       // Инициализация UserRepository
    projectRepo = ProjectRepository(db);                 // Инициализация ProjectRepository
    taskRepo = TaskRepository(db);                       // Инициализация TaskRepository
    dashboardRepo = DashboardRepository(db);             // Инициализация DashboardRepository
  });                                                    // Завершение setUp

  tearDown(() async {                                    // Выполняется после каждого теста
    await db.close();                                    // Закрытие соединения с БД
  });                                                    // Завершение tearDown

  group('TaskFlow Unit & Integration Tests (15+ тестов):', () { // Группа всех системных тестов

    // ТЕСТ 1: Создание пользователей и просмотр списка
    test('1. Создание пользователя и получение по ID', () async { // Тест создания пользователя
      final user = await userRepo.createUser(            // Создаем пользователя
        name: 'Даниил Иванов',                           // Имя
        email: 'daniil@test.dev',                        // Уникальный email
      );                                                 // Завершение createUser
      expect(user.id, isPositive);                       // ID должен быть сгенерирован (больше 0)
      expect(user.name, 'Даниил Иванов');                // Имя сохранено
      expect(user.email, 'daniil@test.dev');             // Email сохранен

      final fetched = await userRepo.getUserById(user.id); // Запрос по ID
      expect(fetched, isNotNull);                        // Пользователь найден в базе
      expect(fetched!.name, user.name);                  // Данные совпадают
    });                                                  // Конец теста 1

    // ТЕСТ 2: Ограничение уникальности email (Unique constraint)
    test('2. Уникальность email: повторный email выбрасывает DuplicateEmailException', () async { // Проверка уникальности
      await userRepo.createUser(name: 'Пользователь 1', email: 'unique@test.dev'); // Первый пользователь
      expect(                                            // Ожидаем исключение при дубликате
        () => userRepo.createUser(name: 'Пользователь 2', email: 'unique@test.dev'), // Тот же email
        throwsA(isA<DuplicateEmailException>()),         // Должно выбросить DuplicateEmailException
      );                                                 // Завершение expect
    });                                                  // Конец теста 2

    // ТЕСТ 3: Запрет удаления пользователя с незавершенными задачами (п. 2.1)
    test('3. Запрет удаления пользователя при наличии незавершённых задач', () async { // Тест запрета удаления
      final user = await userRepo.createUser(name: 'Исполнитель', email: 'worker@test.dev'); // Пользователь
      final project = await projectRepo.createProject(name: 'Проект 1', description: 'Описание'); // Проект
      await projectRepo.addMemberToProject(projectId: project.id, userId: user.id); // Добавляем в проект

      await taskRepo.createTask(                         // Создаем активную задачу на исполнителя
        name: 'Срочная задача',                          // Имя задачи
        description: 'В работе',                         // Описание
        projectId: project.id,                           // Проект
        assigneeId: user.id,                             // Назначен данный исполнитель
        status: TaskStatus.inProgress,                   // Статус незавершенный!
        deadline: DateTime.now().add(const Duration(days: 2)), // Дедлайн
      );                                                 // Завершение createTask

      // Попытка удалить пользователя должна завершиться исключением
      expect(                                            // Ожидание ошибки
        () => userRepo.deleteUser(user.id),              // Удаление
        throwsA(isA<UserHasActiveTasksException>()),     // Выбрасывается UserHasActiveTasksException
      );                                                 // Завершение expect
    });                                                  // Конец теста 3

    // ТЕСТ 4: Успешное удаление пользователя после завершения его задач
    test('4. Успешное удаление пользователя, если все задачи завершены', () async { // Тест успешного удаления
      final user = await userRepo.createUser(name: 'Завершивший', email: 'done.user@test.dev'); // Пользователь
      final project = await projectRepo.createProject(name: 'Проект 2', description: 'Тест'); // Проект
      await projectRepo.addMemberToProject(projectId: project.id, userId: user.id); // Участник

      final task = await taskRepo.createTask(            // Создаем задачу
        name: 'Задача',                                  // Имя
        description: 'Описание',                         // Описание
        projectId: project.id,                           // Проект
        assigneeId: user.id,                             // Исполнитель
        status: TaskStatus.todo,                         // Исходный статус
        deadline: DateTime.now().add(const Duration(days: 1)), // Дедлайн
      );                                                 // Завершение createTask

      // Переводим задачу в статус done (завершена)
      await taskRepo.updateTaskStatus(taskId: task.id, newStatus: TaskStatus.done, changedByUserId: user.id); // Смена статуса

      // Теперь удаление должно пройти успешно
      await userRepo.deleteUser(user.id);                // Удаление
      final deleted = await userRepo.getUserById(user.id); // Проверка
      expect(deleted, isNull);                           // Пользователь удален
    });                                                  // Конец теста 4

    // ТЕСТ 5: Создание и управление проектами (п. 2.2)
    test('5. Создание и редактирование проекта', () async { // Тест проекта
      final project = await projectRepo.createProject(   // Создание
        name: 'TaskFlow Mobile',                         // Имя
        description: 'Разработка на Flutter',            // Описание
        status: ProjectStatus.active,                    // Статус
      );                                                 // Завершение createProject
      expect(project.id, isPositive);                    // ID > 0
      expect(project.name, 'TaskFlow Mobile');           // Имя

      await projectRepo.updateProject(                   // Обновление проекта
        id: project.id,                                  // ID
        name: 'TaskFlow 2.0',                            // Новое имя
        description: 'Обновленное описание',             // Новое описание
        status: ProjectStatus.completed,                 // Завершен
      );                                                 // Завершение updateProject

      final updated = await projectRepo.getProjectById(project.id); // Запрос
      expect(updated!.name, 'TaskFlow 2.0');             // Новое имя в SQLite
      expect(updated.status, ProjectStatus.completed);   // Статус completed
    });                                                  // Конец теста 5

    // ТЕСТ 6: Добавление участников и роли в проекте (п. 2.2)
    test('6. Добавление участников и смена роли (Owner, Admin, Member)', () async { // Тест участников
      final user = await userRepo.createUser(name: 'Алиса', email: 'alice@test.dev'); // Пользователь
      final project = await projectRepo.createProject(name: 'Проект команды', description: 'Тест'); // Проект

      await projectRepo.addMemberToProject(              // Добавляем участника
        projectId: project.id,                           // Проект
        userId: user.id,                                 // Пользователь
        role: ProjectRole.member,                        // Роль Member
      );                                                 // Завершение addMemberToProject

      var members = await projectRepo.getProjectMembers(project.id); // Получение участников
      expect(members.length, 1);                         // Ровно 1 участник
      expect(members.first.role, ProjectRole.member);    // Роль Member

      // Смена роли на Admin
      await projectRepo.updateMemberRole(projectId: project.id, userId: user.id, newRole: ProjectRole.admin); // Смена роли
      members = await projectRepo.getProjectMembers(project.id); // Запрос
      expect(members.first.role, ProjectRole.admin);     // Роль Admin
    });                                                  // Конец теста 6

    // ТЕСТ 7: Запрет повторного добавления одного пользователя в проект (п. 5.4)
    test('7. Запрет повторного добавления одного пользователя в один проект', () async { // Тест дубликата участника
      final user = await userRepo.createUser(name: 'Боб', email: 'bob@test.dev'); // Пользователь
      final project = await projectRepo.createProject(name: 'Проект Боба', description: 'Тест'); // Проект

      await projectRepo.addMemberToProject(projectId: project.id, userId: user.id); // Первое добавление
      expect(                                            // Второе добавление
        () => projectRepo.addMemberToProject(projectId: project.id, userId: user.id), // Повтор
        throwsA(isA<DuplicateProjectMemberException>()), // Должно выбросить DuplicateProjectMemberException
      );                                                 // Завершение expect
    });                                                  // Конец теста 7

    // ТЕСТ 8: Запрет создания задачи без проекта (п. 5.4)
    test('8. Запрет создания задачи без проекта', () async { // Тест задачи без проекта
      expect(                                            // Ожидание исключения
        () => taskRepo.createTask(                       // Создание
          name: 'Задача без проекта',                    // Имя
          description: 'Тест',                           // Описание
          projectId: 999999,                             // Несуществующий ID проекта
          deadline: DateTime.now(),                      // Дедлайн
        ),                                               // Завершение createTask
        throwsA(isA<TaskWithoutProjectException>()),     // Выбрасывается TaskWithoutProjectException
      );                                                 // Завершение expect
    });                                                  // Конец теста 8

    // ТЕСТ 9: Проверка исполнителя (только участник проекта, п. 2.3, 5.4)
    test('9. Назначение исполнителя не состоящего в проекте запрещено', () async { // Тест не-участника
      final outsider = await userRepo.createUser(name: 'Внешний пользователь', email: 'outsider@test.dev'); // Пользователь не в проекте
      final project = await projectRepo.createProject(name: 'Закрытый проект', description: 'Тест'); // Проект

      expect(                                            // Попытка назначить outsider
        () => taskRepo.createTask(                       // Создание
          name: 'Задача',                                // Имя
          description: 'Описание',                       // Описание
          projectId: project.id,                         // Проект
          assigneeId: outsider.id,                       // Не состоит в project!
          deadline: DateTime.now(),                      // Дедлайн
        ),                                               // Завершение createTask
        throwsA(isA<AssigneeNotInProjectException>()),   // Выбрасывается AssigneeNotInProjectException
      );                                                 // Завершение expect
    });                                                  // Конец теста 9

    // ТЕСТ 10: Транзакция создания задачи и первой записи истории (п. 4.1)
    test('10. Создание задачи и добавление первой записи истории в одной транзакции', () async { // Тест транзакции
      final user = await userRepo.createUser(name: 'Создатель', email: 'creator@test.dev'); // Создатель
      final project = await projectRepo.createProject(name: 'Проект транзакций', description: 'Тест'); // Проект
      await projectRepo.addMemberToProject(projectId: project.id, userId: user.id); // Участник

      final task = await taskRepo.createTask(            // Создание задачи
        name: 'Транзакционная задача',                   // Имя
        description: 'Проверка аудита',                  // Описание
        projectId: project.id,                           // Проект
        assigneeId: user.id,                             // Исполнитель
        status: TaskStatus.todo,                         // Статус
        deadline: DateTime.now().add(const Duration(days: 5)), // Дедлайн
        creatorUserId: user.id,                          // Создатель
      );                                                 // Завершение createTask

      expect(task.id, isPositive);                       // Задача создана
      // Проверяем наличие первой записи в таблице task_histories
      final history = await taskRepo.watchTaskHistory(task.id).first; // Запрос истории
      expect(history.length, 1);                         // Ровно одна запись истории
      expect(history.first.history.newStatus, 'todo');   // Новый статус todo
      expect(history.first.history.oldStatus, isNull);   // Предыдущий статус отсутствует
      expect(history.first.history.details, 'Задача создана'); // Описание первого события
    });                                                  // Конец теста 10

    // ТЕСТ 11: Ограничение количества задач (максимум 3 на один дедлайн, п. 5.3)
    test('11. Запрет назначения более 3 незавершенных задач на один дедлайн исполнителю', () async { // Тест лимита 3 задач
      final user = await userRepo.createUser(name: 'Загруженный', email: 'busy@test.dev'); // Пользователь
      final project = await projectRepo.createProject(name: 'Проект дедлайнов', description: 'Тест'); // Проект
      await projectRepo.addMemberToProject(projectId: project.id, userId: user.id); // Участник
      final targetDate = DateTime(2026, 12, 1, 10, 0);   // Конкретная дата дедлайна

      // Создаем 3 незавершенные задачи на одну дату
      for (var i = 1; i <= 3; i++) {                     // Создание 3 задач
        await taskRepo.createTask(                       // Создание задачи i
          name: 'Задача #$i',                            // Имя
          description: 'Описание',                       // Описание
          projectId: project.id,                         // Проект
          assigneeId: user.id,                           // Исполнитель
          deadline: targetDate.add(Duration(hours: i)),  // Тот же календарный день!
        );                                               // Завершение createTask
      }                                                  // Конец цикла

      // Попытка назначить 4-ю задачу на эту же дату должна завершиться исключением
      expect(                                            // Ожидание исключения
        () => taskRepo.createTask(                       // 4-я задача
          name: 'Задача #4 (перегрузка)',                // Имя
          description: 'Должна быть отклонена',          // Описание
          projectId: project.id,                         // Проект
          assigneeId: user.id,                           // Тот же исполнитель
          deadline: targetDate.add(const Duration(hours: 4)), // Тот же день
        ),                                               // Завершение createTask
        throwsA(isA<AssigneeTaskLimitExceededException>()), // Выбрасывается AssigneeTaskLimitExceededException
      );                                                 // Завершение expect
    });                                                  // Конец теста 11

    // ТЕСТ 12: Изменение статуса и сохранение истории (п. 2.4)
    test('12. Изменение статуса автоматически сохраняет историю изменений', () async { // Тест истории статусов
      final user = await userRepo.createUser(name: 'Тестер', email: 'tester@test.dev'); // Пользователь
      final project = await projectRepo.createProject(name: 'Проект', description: 'Тест'); // Проект
      await projectRepo.addMemberToProject(projectId: project.id, userId: user.id); // Участник

      final task = await taskRepo.createTask(            // Создание задачи
        name: 'Задача для статуса',                      // Имя
        description: 'Тест',                             // Описание
        projectId: project.id,                           // Проект
        status: TaskStatus.todo,                         // Начальный статус
        deadline: DateTime.now().add(const Duration(days: 3)), // Дедлайн
      );                                                 // Завершение createTask

      // Меняем статус на inProgress
      await taskRepo.updateTaskStatus(taskId: task.id, newStatus: TaskStatus.inProgress, changedByUserId: user.id); // В работу
      // Меняем статус на done
      await taskRepo.updateTaskStatus(taskId: task.id, newStatus: TaskStatus.done, changedByUserId: user.id); // Завершена

      final history = await taskRepo.watchTaskHistory(task.id).first; // Запрос истории
      expect(history.length, 3);                         // Создание + 2 смены = 3 записи истории
      expect(history[0].history.newStatus, 'done');      // Последняя запись: done
      expect(history[0].history.oldStatus, 'inProgress');// Старый статус: inProgress
      expect(history[1].history.newStatus, 'inProgress');// Предпоследняя: inProgress
    });                                                  // Конец теста 12

    // ТЕСТ 13: Отмена изменений (Undo, п. 5.2)
    test('13. Отмена последнего изменения статуса задачи (Undo)', () async { // Тест Undo
      final user = await userRepo.createUser(name: 'Undo-пользователь', email: 'undo@test.dev'); // Пользователь
      final project = await projectRepo.createProject(name: 'Проект Undo', description: 'Тест'); // Проект
      await projectRepo.addMemberToProject(projectId: project.id, userId: user.id); // Участник

      final task = await taskRepo.createTask(            // Создание
        name: 'Задача для Undo',                         // Имя
        description: 'Тест',                             // Описание
        projectId: project.id,                           // Проект
        status: TaskStatus.todo,                         // Исходно: todo
        deadline: DateTime.now().add(const Duration(days: 2)), // Дедлайн
      );                                                 // Завершение createTask

      // Меняем статус на inProgress
      await taskRepo.updateTaskStatus(taskId: task.id, newStatus: TaskStatus.inProgress, changedByUserId: user.id); // Смена статуса
      var currentTask = await taskRepo.getTaskById(task.id); // Запрос
      expect(currentTask!.task.status, TaskStatus.inProgress); // Сейчас inProgress

      // Выполняем отмену (Undo)
      await taskRepo.undoLastStatusChange(taskId: task.id, requestedByUserId: user.id); // Undo
      currentTask = await taskRepo.getTaskById(task.id); // Запрос
      expect(currentTask!.task.status, TaskStatus.todo); // Статус успешно возвращен к todo!
    });                                                  // Конец теста 13

    // ТЕСТ 14: Комментарии и проверка авторства при удалении (п. 2.5)
    test('14. Добавление комментариев и удаление только автором', () async { // Тест комментариев
      final author = await userRepo.createUser(name: 'Автор', email: 'author@test.dev'); // Автор
      final otherUser = await userRepo.createUser(name: 'Другой', email: 'other@test.dev'); // Другой
      final project = await projectRepo.createProject(name: 'Проект комментов', description: 'Тест'); // Проект

      final task = await taskRepo.createTask(            // Создание задачи
        name: 'Задача с комментами',                     // Имя
        description: 'Тест',                             // Описание
        projectId: project.id,                           // Проект
        deadline: DateTime.now().add(const Duration(days: 1)), // Дедлайн
      );                                                 // Завершение createTask

      await taskRepo.addComment(taskId: task.id, authorId: author.id, text: 'Первый комментарий'); // Добавление
      var comments = await taskRepo.watchCommentsForTask(task.id).first; // Запрос комментариев
      expect(comments.length, 1);                        // 1 комментарий
      expect(comments.first.comment.content, 'Первый комментарий'); // Текст
      final commentId = comments.first.comment.id;       // ID комментария

      // Попытка удалить комментарий чужим пользователем
      expect(                                            // Ожидание исключения
        () => taskRepo.deleteComment(commentId: commentId, currentUserId: otherUser.id), // Чужой ID
        throwsA(isA<UnauthorizedCommentDeleteException>()), // Должно выбросить ошибку прав доступа
      );                                                 // Завершение expect

      // Удаление автором должно пройти успешно
      await taskRepo.deleteComment(commentId: commentId, currentUserId: author.id); // Удаление автором
      comments = await taskRepo.watchCommentsForTask(task.id).first; // Запрос
      expect(comments.isEmpty, isTrue);                  // Комментарий успешно удален
    });                                                  // Конец теста 14

    // ТЕСТ 15: Корзина задач (Soft Delete) и восстановление (п. 5.1)
    test('15. Soft Delete: исключение из основных списков, просмотр корзины и восстановление', () async { // Тест корзины
      final project = await projectRepo.createProject(name: 'Проект Корзины', description: 'Тест'); // Проект
      final task = await taskRepo.createTask(            // Задача
        name: 'Задача в корзину',                        // Имя
        description: 'Тест',                             // Описание
        projectId: project.id,                           // Проект
        deadline: DateTime.now().add(const Duration(days: 2)), // Дедлайн
      );                                                 // Завершение createTask

      // 1. Задача видна в основном списке
      var activeTasks = await taskRepo.getTasks(const TaskFilter()); // Основной фильтр
      expect(activeTasks.any((t) => t.task.id == task.id), isTrue); // Присутствует

      // 2. Выполняем Soft Delete
      await taskRepo.softDeleteTask(task.id);            // Помещаем в корзину

      // 3. Задача исчезла из основного списка
      activeTasks = await taskRepo.getTasks(const TaskFilter()); // Основной фильтр
      expect(activeTasks.any((t) => t.task.id == task.id), isFalse); // Исключена!

      // 4. Задача видна в корзине (includeDeleted: true)
      final trashTasks = await taskRepo.getTasks(const TaskFilter(includeDeleted: true)); // Корзина
      expect(trashTasks.any((t) => t.task.id == task.id), isTrue); // Присутствует в корзине

      // 5. Восстановление задачи из корзины
      await taskRepo.restoreTask(task.id);               // Восстановление
      activeTasks = await taskRepo.getTasks(const TaskFilter()); // Запрос
      expect(activeTasks.any((t) => t.task.id == task.id), isTrue); // Снова активна!
    });                                                  // Конец теста 15

    // ТЕСТ 16: Расчет статистики дашборда прямыми SQL-запросами (п. 2.7)
    test('16. Расчет аналитических показателей дашборда через SQL к SQLite', () async { // Тест аналитики
      final user = await userRepo.createUser(name: 'Исполнитель статистики', email: 'stat@test.dev'); // Пользователь
      final project = await projectRepo.createProject(name: 'Проект аналитики', description: 'Тест'); // Проект
      await projectRepo.addMemberToProject(projectId: project.id, userId: user.id); // Участник

      // Создаем выполненную задачу
      final t1 = await taskRepo.createTask(              // Задача 1
        name: 'Сделано', description: 'Тест', projectId: project.id, assigneeId: user.id, // Поля
        priority: TaskPriority.critical, status: TaskStatus.todo, deadline: DateTime.now().add(const Duration(days: 1)), // Дедлайн
      );                                                 // Завершение t1
      await taskRepo.updateTaskStatus(taskId: t1.id, newStatus: TaskStatus.done, changedByUserId: user.id); // Завершена

      // Создаем просроченную задачу
      await taskRepo.createTask(                         // Задача 2
        name: 'Просрочено', description: 'Тест', projectId: project.id, assigneeId: user.id, // Поля
        priority: TaskPriority.high, status: TaskStatus.inProgress, // В работе
        deadline: DateTime.now().subtract(const Duration(days: 2)), // Дедлайн прошел 2 дня назад!
      );                                                 // Завершение t2

      final stats = await dashboardRepo.getStatistics(); // Расчет SQL-запросами
      expect(stats.totalProjects, 1);                    // 1 проект
      expect(stats.totalTasks, 2);                       // 2 активные задачи
      expect(stats.completedTasks, 1);                   // 1 завершена
      expect(stats.incompleteTasks, 1);                 // 1 не завершена
      expect(stats.overdueTasks, 1);                     // 1 просрочена
      expect(stats.tasksByPriority[TaskPriority.critical], 1); // 1 critical
      expect(stats.tasksByPriority[TaskPriority.high], 1); // 1 high
      expect(stats.projectProgressList.first.completionPercentage, 50.0); // 50% готовности проекта
    });                                                  // Конец теста 16

    // ТЕСТ 17: Фильтрация, поиск по LIKE и пагинация задач (п. 2.3, 4.4)
    test('17. Полнотекстовый поиск (LIKE), фильтрация по статусу и пагинация', () async { // Тест поиска и пагинации
      final project = await projectRepo.createProject(name: 'Проект Поиска', description: 'Тест'); // Проект
      for (var i = 1; i <= 5; i++) {                     // Создаем 5 задач
        await taskRepo.createTask(                       // Создание задачи
          name: i == 3 ? 'Специальный поиск Drift' : 'Обычная задача #$i', // Уникальное название
          description: 'Описание #$i',                   // Описание
          projectId: project.id,                         // Проект
          priority: TaskPriority.low,                    // Приоритет
          status: i.isEven ? TaskStatus.done : TaskStatus.todo, // Четные — done, нечетные — todo
          deadline: DateTime.now().add(Duration(days: i)), // Дедлайн
        );                                               // Завершение createTask
      }                                                  // Конец цикла

      // Поиск по слову "Drift"
      final searchResult = await taskRepo.getTasks(const TaskFilter(searchQuery: 'Drift')); // Поиск
      expect(searchResult.length, 1);                    // Найдена ровно 1 задача
      expect(searchResult.first.task.name, 'Специальный поиск Drift'); // Имя совпадает

      // Фильтр по статусу done
      final doneTasks = await taskRepo.getTasks(const TaskFilter(status: TaskStatus.done)); // Фильтр
      expect(doneTasks.length, 2);                       // Ровно 2 завершенные задачи

      // Пагинация: limit: 2, offset: 0 -> 2 задачи
      final page1 = await taskRepo.getTasks(const TaskFilter(limit: 2, offset: 0)); // Страница 1
      expect(page1.length, 2);                           // 2 записи

      // Пагинация: limit: 2, offset: 2 -> 2 задачи
      final page2 = await taskRepo.getTasks(const TaskFilter(limit: 2, offset: 2)); // Страница 2
      expect(page2.length, 2);                           // 2 записи
      expect(page1.first.task.id != page2.first.task.id, isTrue); // Разные записи на разных страницах
    });                                                  // Конец теста 17

    // ТЕСТ 18: Миграция базы данных Drift v1 -> v2 (добавление priority со значением medium, п. 4.2)
    test('18. Миграция Drift схемы v1 -> v2: добавление колонки priority и установка medium', () async { // Тест миграции
      final rawSqlite = sql.sqlite3.openInMemory();      // Создаем сырую SQLite базу данных в памяти

      // Создаем базовые таблицы схемы v1 вручную (в v1 поле priority отсутствует)
      rawSqlite.execute('''
        CREATE TABLE users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          email TEXT NOT NULL UNIQUE,
          registration_date INTEGER NOT NULL
        );
        CREATE TABLE projects (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          description TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          completion_date INTEGER,
          status TEXT NOT NULL
        );
        CREATE TABLE tasks (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          description TEXT NOT NULL,
          project_id INTEGER NOT NULL,
          assignee_id INTEGER,
          status TEXT NOT NULL,
          deadline INTEGER NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          deleted_at INTEGER
        );
        CREATE TABLE project_members (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          project_id INTEGER NOT NULL,
          user_id INTEGER NOT NULL,
          role TEXT NOT NULL,
          joined_at INTEGER NOT NULL
        );
        CREATE TABLE comments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          text TEXT NOT NULL,
          author_id INTEGER NOT NULL,
          task_id INTEGER NOT NULL,
          created_at INTEGER NOT NULL
        );
        CREATE TABLE attachments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          file_name TEXT NOT NULL,
          file_path TEXT NOT NULL,
          task_id INTEGER NOT NULL,
          created_at INTEGER NOT NULL
        );
        CREATE TABLE task_histories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          task_id INTEGER NOT NULL,
          old_status TEXT,
          new_status TEXT NOT NULL,
          changed_by_user_id INTEGER,
          details TEXT,
          changed_at INTEGER NOT NULL
        );
      ''');                                              // Выполнение DDL схемы v1

      // Вставляем проект и задачу в схеме v1 (где поля priority еще НЕТ)
      rawSqlite.execute("INSERT INTO projects (name, description, created_at, status) VALUES ('Проект v1', 'Тест', 1000, 'active');"); // Проект
      rawSqlite.execute("INSERT INTO tasks (name, description, project_id, status, deadline, created_at, updated_at) VALUES ('Старая задача v1', 'Описание', 1, 'todo', 2000, 1000, 1000);"); // Задача

      // Устанавливаем user_version = 1 для имитации схемы версии 1
      rawSqlite.execute('PRAGMA user_version = 1;');     // Версия схемы 1

      // Открываем AppDatabase (у которой schemaVersion = 2) поверх существующей базы данных v1
      final migratedDb = AppDatabase.forTesting(NativeDatabase.opened(rawSqlite)); // Инициализация с запуском onUpgrade
      // Выполняем тестовый запрос чтобы отработал жизненный цикл миграции Drift
      final migratedTasks = await migratedDb.select(migratedDb.tasks).get(); // Чтение из обновленной схемы

      expect(migratedTasks.length, 1);                   // Запись успешно сохранилась без потери данных!
      expect(migratedTasks.first.name, 'Старая задача v1'); // Название сохранено
      // Проверяем требование 4.2: во второй версии установлено значение medium для всех ранее созданных задач
      expect(migratedTasks.first.priority, TaskPriority.medium); // Значение priority = medium!
      await migratedDb.close();                          // Закрытие тестовой БД
    });                                                  // Конец теста 18
  });                                                    // Завершение group
}                                                        // Конец функции main
