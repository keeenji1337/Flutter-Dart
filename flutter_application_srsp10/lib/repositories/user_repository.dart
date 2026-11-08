import 'package:drift/drift.dart';                           // Компоненты построения запросов Drift (Value, etc.)
import '../core/errors/exceptions.dart';                  // Кастомные исключения бизнес-правил
import '../database/app_database.dart';                  // Сгенерированный класс базы данных Drift
import '../models/task_status.dart';                     // Перечисление статусов задач

// Репозиторий для управления пользователями и их задачами в системе TaskFlow
class UserRepository {                                   // Класс слоя данных для работы с пользователями
  final AppDatabase db;                                  // Ссылка на синглтон/экземпляр базы данных Drift

  UserRepository(this.db);                               // Внедрение зависимости базы данных через конструктор

  // Получение полного списка пользователей
  Future<List<UserEntry>> getAllUsers() async {          // Асинхронное получение всех пользователей
    return await db.select(db.users).get();              // Выполняем SELECT * FROM users
  }                                                      // Завершение getAllUsers

  // Реактивный поток списка пользователей с автообновлением UI
  Stream<List<UserEntry>> watchAllUsers() {              // Возвращает стрим пользователей при любых изменениях
    return db.select(db.users).watch();                  // Реактивный стрим через Drift watch()
  }                                                      // Завершение watchAllUsers

  // Получение пользователя по его идентификатору
  Future<UserEntry?> getUserById(int id) async {         // Поиск пользователя по первичному ключу
    final query = db.select(db.users)                    // Формируем запрос к таблице users
      ..where((tbl) => tbl.id.equals(id));               // Фильтруем по ID
    return await query.getSingleOrNull();                // Возвращаем найденную запись или null
  }                                                      // Завершение getUserById

  // Создание нового пользователя с валидацией уникальности email
  Future<UserEntry> createUser({                         // Метод создания нового профиля пользователя
    required String name,                                // Имя и фамилия пользователя
    required String email,                               // Уникальный адрес электронной почты
    DateTime? registrationDate,                          // Опциональная дата регистрации
  }) async {                                             // Асинхронное тело метода создания
    final trimmedEmail = email.trim().toLowerCase();     // Нормализуем email к нижнему регистру
    final trimmedName = name.trim();                     // Обрезаем лишние пробелы в имени

    // Проверяем уникальность email перед вставкой
    final existing = await (db.select(db.users)          // Поиск существующего пользователя с таким email
          ..where((tbl) => tbl.email.equals(trimmedEmail))) // Условие равенства email
        .getSingleOrNull();                              // Получаем запись если она есть

    if (existing != null) {                              // Если пользователь с таким email уже найден
      throw DuplicateEmailException();                   // Выбрасываем доменное исключение дубликата email
    }                                                    // Конец проверки уникальности

    final companion = UsersCompanion.insert(             // Создаем Companion-объект для вставки новой строки
      name: trimmedName,                                 // Устанавливаем имя
      email: trimmedEmail,                               // Устанавливаем email
      registrationDate: registrationDate != null         // Проверяем задана ли дата регистрации
          ? Value(registrationDate)                      // Оборачиваем дату в Value для Drift
          : const Value.absent(),                        // Либо оставляем значение по умолчанию БД
    );                                                   // Завершение создания companion

    final id = await db.into(db.users).insert(companion); // Вставляем запись в SQLite и получаем auto-id
    return (await getUserById(id))!;                     // Возвращаем созданную сущность из базы
  }                                                      // Завершение createUser

  // Обновление информации пользователя с проверкой уникальности email
  Future<void> updateUser({                              // Метод редактирования профиля
    required int id,                                     // Идентификатор редактируемого пользователя
    required String name,                                // Новое имя пользователя
    required String email,                               // Новый email пользователя
  }) async {                                             // Асинхронное тело метода обновления
    final trimmedEmail = email.trim().toLowerCase();     // Приводим email к нижнему регистру
    final trimmedName = name.trim();                     // Обрезаем пробелы в имени

    // Проверяем, не занят ли данный email другим пользователем
    final existingWithEmail = await (db.select(db.users) // Запрос поиска дубликата по email
          ..where((tbl) =>                               // Условие поиска
              tbl.email.equals(trimmedEmail) &           // Совпадение email
              tbl.id.isNotValue(id)))                    // Но у другого пользователя (id != текущему)
        .getSingleOrNull();                              // Получаем запись или null

    if (existingWithEmail != null) {                     // Если найден другой пользователь с этим email
      throw DuplicateEmailException();                   // Выбрасываем исключение нарушения уникальности
    }                                                    // Конец проверки дубликата

    await (db.update(db.users)..where((tbl) => tbl.id.equals(id))).write( // Обновляем строку по ID
          UsersCompanion(                                // Передаем обновленные значения полей
            name: Value(trimmedName),                    // Новое имя
            email: Value(trimmedEmail),                  // Новый email
          ),                                             // Завершение companion
        );                                               // Завершение записи обновления
  }                                                      // Завершение updateUser

  // Удаление пользователя с контролем незавершенных задач
  Future<void> deleteUser(int id) async {                // Метод безопасного удаления пользователя
    // Требование 2.1: Запрещается удалять пользователя, если за ним закреплены незавершённые задачи
    final activeTasksQuery = db.select(db.tasks)         // Запрос поиска активных задач пользователя
      ..where((tbl) =>                                   // Формируем составное условие
          tbl.assigneeId.equals(id) &                    // Назначен на удаляемого пользователя
          tbl.deletedAt.isNull() &                       // Не находится в корзине (активная задача)
          tbl.status.isIn([                              // Статус незавершенный:
            TaskStatus.todo.name,                        // Задача ожидает выполнения
            TaskStatus.inProgress.name,                  // Задача находится в работе
          ]));                                           // Конец фильтра по статусам

    final activeTasks = await activeTasksQuery.get();    // Выполняем выборку активных задач
    if (activeTasks.isNotEmpty) {                        // Если есть хотя бы одна незавершенная задача
      throw UserHasActiveTasksException();               // Выбрасываем исключение запрета удаления
    }                                                    // Конец проверки активных задач

    // Если незавершенных задач нет, выполняем удаление пользователя
    // Связи в project_members удалятся каскадно (ON DELETE CASCADE),
    // а в завершенных задачах assigneeId будет сброшен в NULL (ON DELETE SET NULL)
    await (db.delete(db.users)..where((tbl) => tbl.id.equals(id))).go(); // Удаляем пользователя из БД
  }                                                      // Завершение deleteUser

  // Просмотр всех активных задач конкретного пользователя
  Future<List<TaskEntry>> getTasksForUser(int userId) async { // Получение задач закрепленных за пользователем
    final query = db.select(db.tasks)                    // Запрос выборки задач
      ..where((tbl) =>                                   // Фильтрация
          tbl.assigneeId.equals(userId) &                // Назначены на данного пользователя
          tbl.deletedAt.isNull())                        // Не удалены в корзину
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]); // Сортировка от новых к старым
    return await query.get();                            // Возвращаем список задач
  }                                                      // Завершение getTasksForUser
}                                                        // Конец класса UserRepository

