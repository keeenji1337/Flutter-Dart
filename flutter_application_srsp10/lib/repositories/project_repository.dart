import 'package:drift/drift.dart';                           // Компоненты запросов Drift
import '../core/errors/exceptions.dart';                  // Кастомные исключения целостности данных
import '../database/app_database.dart';                  // База данных Drift и сгенерированные таблицы
import '../models/project_member_with_user.dart';        // Модель участника проекта с профилем
import '../models/project_role.dart';                    // Перечисление ролей участников
import '../models/project_status.dart';                  // Перечисление статусов проекта

// Репозиторий для управления проектами и проектными командами в TaskFlow
class ProjectRepository {                                // Класс слоя доступа к данным проектов
  final AppDatabase db;                                  // Ссылка на базу данных Drift

  ProjectRepository(this.db);                            // Внедрение зависимости AppDatabase через конструктор

  // Получение полного списка проектов из базы данных
  Future<List<ProjectEntry>> getAllProjects() async {    // Запрос всех существующих проектов
    final query = db.select(db.projects)                 // Выборка из таблицы projects
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]); // Сортировка: новые проекты первыми
    return await query.get();                            // Возврат списка проектов
  }                                                      // Завершение getAllProjects

  // Реактивный поток списка проектов с автоматическим обновлением экранов
  Stream<List<ProjectEntry>> watchAllProjects() {        // Возвращает стрим списка проектов
    final query = db.select(db.projects)                 // Выборка из таблицы projects
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]); // Сортировка по дате создания
    return query.watch();                                // Реактивная подписка watch()
  }                                                      // Завершение watchAllProjects

  // Получение проекта по его идентификатору
  Future<ProjectEntry?> getProjectById(int id) async {   // Поиск проекта по PK
    final query = db.select(db.projects)                 // Запрос к таблице projects
      ..where((tbl) => tbl.id.equals(id));               // Фильтр по ID проекта
    return await query.getSingleOrNull();                // Возврат найденного проекта или null
  }                                                      // Завершение getProjectById

  // Создание нового проекта
  Future<ProjectEntry> createProject({                   // Метод создания нового проекта
    required String name,                                // Название проекта
    required String description,                         // Описание проекта
    DateTime? completionDate,                            // Опциональная дата дедлайна/завершения проекта
    ProjectStatus status = ProjectStatus.active,         // Статус по умолчанию — активный
  }) async {                                             // Асинхронное тело создания
    final companion = ProjectsCompanion.insert(          // Создание Companion для вставки проекта
      name: name.trim(),                                 // Название без лишних пробелов
      description: description.trim(),                   // Описание проекта
      completionDate: completionDate != null             // Проверка наличия даты завершения
          ? Value(completionDate)                        // Передаем дату если указана
          : const Value.absent(),                        // Оставляем null если не указана
      status: status,                                    // Устанавливаем статус проекта
    );                                                   // Завершение ProjectsCompanion

    final id = await db.into(db.projects).insert(companion); // Вставка проекта в SQLite с получением ID
    return (await getProjectById(id))!;                  // Возврат созданной сущности проекта
  }                                                      // Завершение createProject

  // Редактирование информации проекта
  Future<void> updateProject({                           // Метод обновления данных существующего проекта
    required int id,                                     // Идентификатор обновляемого проекта
    required String name,                                // Новое название проекта
    required String description,                         // Новое описание проекта
    DateTime? completionDate,                            // Обновленная дата завершения
    required ProjectStatus status,                       // Новый статус проекта
  }) async {                                             // Асинхронное тело обновления
    await (db.update(db.projects)..where((tbl) => tbl.id.equals(id))).write( // Обновление записи по ID
          ProjectsCompanion(                             // Передача обновленных полей
            name: Value(name.trim()),                    // Обновленное название
            description: Value(description.trim()),      // Обновленное описание
            completionDate: Value(completionDate),       // Обновленная дата завершения
            status: Value(status),                       // Обновленный статус
          ),                                             // Завершение companion
        );                                               // Завершение write
  }                                                      // Завершение updateProject

  // Удаление проекта (все задачи, участники и комментарии удаляются каскадно)
  Future<void> deleteProject(int id) async {             // Метод удаления проекта
    await (db.delete(db.projects)..where((tbl) => tbl.id.equals(id))).go(); // Удаление проекта по ID
  }                                                      // Завершение deleteProject

  // ---------------------------------------------------------------------------
  // УПРАВЛЕНИЕ УЧАСТНИКАМИ ПРОЕКТА (PROJECT MEMBERS)
  // ---------------------------------------------------------------------------

  // Проверка состоит ли пользователь в данном проекте
  Future<bool> isUserInProject({                         // Проверяет членство пользователя в проекте
    required int projectId,                              // ID проекта
    required int userId,                                 // ID проверяемого пользователя
  }) async {                                             // Асинхронное тело проверки
    final query = db.select(db.projectMembers)           // Запрос к таблице участников
      ..where((tbl) =>                                   // Фильтр по паре ключей
          tbl.projectId.equals(projectId) &              // ID проекта совпадает
          tbl.userId.equals(userId));                    // ID пользователя совпадает
    final record = await query.getSingleOrNull();        // Выборка единственной записи
    return record != null;                               // true если запись найдена в БД
  }                                                      // Завершение isUserInProject

  // Добавление участника в команду проекта с назначением роли
  Future<void> addMemberToProject({                      // Добавление связи пользователя с проектом
    required int projectId,                              // Идентификатор проекта
    required int userId,                                 // Идентификатор пользователя
    ProjectRole role = ProjectRole.member,               // Роль (по умолчанию member)
  }) async {                                             // Асинхронное тело добавления участника
    // Требование 5.4: Запретить повторное добавление одного пользователя в один проект
    final alreadyMember = await isUserInProject(         // Проверяем наличие участника
      projectId: projectId,                              // Проверяемый проект
      userId: userId,                                    // Проверяемый пользователь
    );                                                   // Получение результата проверки

    if (alreadyMember) {                                 // Если пользователь уже включен в проект
      throw DuplicateProjectMemberException();           // Выбрасываем доменное исключение
    }                                                    // Конец проверки дубликата

    final companion = ProjectMembersCompanion.insert(    // Создаем Companion для добавления участника
      projectId: projectId,                              // ID проекта
      userId: userId,                                    // ID пользователя
      role: role,                                        // Назначенная роль
    );                                                   // Завершение companion

    await db.into(db.projectMembers).insert(companion);  // Вставка записи участника в SQLite
  }                                                      // Завершение addMemberToProject

  // Удаление участника из проекта
  Future<void> removeMemberFromProject({                 // Удаление участника из состава команды
    required int projectId,                              // Идентификатор проекта
    required int userId,                                 // Идентификатор удаляемого пользователя
  }) async {                                             // Асинхронное тело удаления
    await (db.delete(db.projectMembers)                  // Удаление из таблицы project_members
          ..where((tbl) =>                               // Условие удаления
              tbl.projectId.equals(projectId) &          // По ID проекта
              tbl.userId.equals(userId)))                // По ID пользователя
        .go();                                           // Выполнение удаления
  }                                                      // Завершение removeMemberFromProject

  // Изменение роли участника в проекте (Owner, Admin, Member)
  Future<void> updateMemberRole({                        // Смена полномочий участника
    required int projectId,                              // Идентификатор проекта
    required int userId,                                 // Идентификатор участника
    required ProjectRole newRole,                        // Новая назначенная роль
  }) async {                                             // Асинхронное тело смены роли
    await (db.update(db.projectMembers)                  // Обновление таблицы участников
          ..where((tbl) =>                               // Поиск нужной записи
              tbl.projectId.equals(projectId) &          // Проект
              tbl.userId.equals(userId)))                // Пользователь
        .write(                                          // Запись обновлений
          ProjectMembersCompanion(                       // Companion с новой ролью
            role: Value(newRole),                        // Присвоение новой роли
          ),                                             // Завершение companion
        );                                               // Завершение write
  }                                                      // Завершение updateMemberRole

  // Реактивный поток списка участников проекта с профилями пользователей (JOIN)
  Stream<List<ProjectMemberWithUser>> watchProjectMembers(int projectId) { // Стрим участников с профилями
    final query = db.select(db.projectMembers).join([    // Выполняем JOIN таблицы участников с users
      innerJoin(                                         // Внутреннее объединение (INNER JOIN)
        db.users,                                        // С таблицей пользователей
        db.users.id.equalsExp(db.projectMembers.userId), // Связка по users.id = project_members.user_id
      ),                                                 // Завершение innerJoin
    ])                                                   // Завершение join
      ..where(db.projectMembers.projectId.equals(projectId)); // Фильтрация по конкретному проекту

    return query.watch().map((rows) {                    // Реактивная подписка и маппинг строк
      return rows.map((row) {                            // Преобразование каждой строки SQL в модель
        final member = row.readTable(db.projectMembers); // Читаем поля записи project_members
        final user = row.readTable(db.users);            // Читаем поля записи users
        return ProjectMemberWithUser(                    // Формируем сводный объект участника
          memberRecordId: member.id,                     // ID записи членства
          projectId: member.projectId,                   // ID проекта
          userId: user.id,                               // ID пользователя
          userName: user.name,                           // Имя пользователя
          userEmail: user.email,                         // Email пользователя
          role: member.role,                             // Роль в проекте
          joinedAt: member.joinedAt,                     // Дата включения
        );                                               // Завершение создания модели
      }).toList();                                       // Преобразование в итоговый список
    });                                                  // Завершение watch().map
  }                                                      // Конец watchProjectMembers

  // Разовое получение списка участников проекта
  Future<List<ProjectMemberWithUser>> getProjectMembers(int projectId) async { // Разовая выборка участников
    return await watchProjectMembers(projectId).first;   // Получение первого актуального значения из потока
  }                                                      // Завершение getProjectMembers
}                                                        // Конец класса ProjectRepository

