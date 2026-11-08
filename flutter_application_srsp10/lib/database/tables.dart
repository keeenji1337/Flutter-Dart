import 'package:drift/drift.dart';                           // Библиотека Drift для реактивного взаимодействия с SQLite
import '../models/project_role.dart';                    // Перечисление ролей участников в проекте
import '../models/project_status.dart';                  // Перечисление статусов проекта
import '../models/task_priority.dart';                   // Перечисление уровней приоритета задач
import '../models/task_status.dart';                     // Перечисление статусов выполнения задач

// Таблица пользователей системы TaskFlow
@DataClassName('UserEntry')                              // Имя сгенерированного класса сущности пользователя
class Users extends Table {                              // Описание таблицы 'users' в SQLite
  IntColumn get id => integer().autoIncrement()();       // Первичный ключ (PK) с автоинкрементом
  TextColumn get name =>                                 // Имя пользователя (от 1 до 100 символов)
      text().withLength(min: 1, max: 100)();             // Ограничение длины имени
  TextColumn get email =>                                // Уникальный адрес электронной почты
      text().unique()();                                 // Ограничение UNIQUE на уровне БД
  DateTimeColumn get registrationDate =>                 // Дата и время регистрации пользователя
      dateTime().withDefault(currentDateAndTime)();      // Значение по умолчанию — текущий момент
}                                                        // Конец таблицы Users

// Таблица проектов
@DataClassName('ProjectEntry')                           // Имя сгенерированного класса сущности проекта
class Projects extends Table {                           // Описание таблицы 'projects' в SQLite
  IntColumn get id => integer().autoIncrement()();       // Первичный ключ (PK) проекта
  TextColumn get name =>                                 // Название проекта (от 1 до 150 символов)
      text().withLength(min: 1, max: 150)();             // Ограничение длины названия
  TextColumn get description => text()();                // Текстовое описание целей и задач проекта
  DateTimeColumn get createdAt =>                        // Дата и время создания проекта
      dateTime().withDefault(currentDateAndTime)();      // Значение по умолчанию — текущее время
  DateTimeColumn get completionDate =>                   // Плановая или фактическая дата завершения
      dateTime().nullable()();                           // Поле является опциональным (может быть null)
  TextColumn get status =>                               // Текущий статус проекта (active/completed/archived)
      textEnum<ProjectStatus>()();                       // Типизированное сохранение enum как строки
}                                                        // Конец таблицы Projects

// Таблица участников проектов (связь Many-to-Many между Users и Projects)
@DataClassName('ProjectMemberEntry')                     // Имя класса сущности участника проекта
class ProjectMembers extends Table {                     // Таблица 'project_members' для связи M:M
  IntColumn get id => integer().autoIncrement()();       // Первичный ключ записи участника
  IntColumn get projectId => integer().references(       // Внешний ключ (FK) на таблицу проектов
        Projects,                                        // Ссылается на таблицу Projects
        #id,                                             // На поле id в Projects
        onDelete: KeyAction.cascade,                     // Каскадное удаление участников при удалении проекта
      )();                                               // Завершение объявления projectId
  IntColumn get userId => integer().references(          // Внешний ключ (FK) на таблицу пользователей
        Users,                                           // Ссылается на таблицу Users
        #id,                                             // На поле id в Users
        onDelete: KeyAction.cascade,                     // Каскадное удаление участника при удалении пользователя
      )();                                               // Завершение объявления userId
  TextColumn get role => textEnum<ProjectRole>()();      // Роль участника в проекте: owner, admin или member
  DateTimeColumn get joinedAt =>                         // Дата включения пользователя в команду проекта
      dateTime().withDefault(currentDateAndTime)();      // По умолчанию текущий момент времени

  @override                                              // Определение составных уникальных ключей таблицы
  List<Set<Column>> get uniqueKeys => [                  // Ограничение уникальности пары (projectId, userId)
        {projectId, userId},                             // Запрещает повторное добавление одного пользователя в проект
      ];                                                 // Завершение списка уникальных ключей
}                                                        // Конец таблицы ProjectMembers

// Таблица задач проекта
@DataClassName('TaskEntry')                              // Имя сгенерированного класса сущности задачи
class Tasks extends Table {                              // Описание таблицы 'tasks' в SQLite
  IntColumn get id => integer().autoIncrement()();       // Первичный ключ задачи
  TextColumn get name =>                                 // Название задачи (от 1 до 200 символов)
      text().withLength(min: 1, max: 200)();             // Ограничение длины названия
  TextColumn get description => text()();                // Подробное описание и требования к задаче
  IntColumn get projectId => integer().references(       // Внешний ключ к проекту (задача не может быть без проекта)
        Projects,                                        // Ссылается на Projects
        #id,                                             // На поле id в Projects
        onDelete: KeyAction.cascade,                     // Удаление задач при удалении проекта
      )();                                               // Завершение объявления projectId
  IntColumn get assigneeId => integer().nullable().references( // Внешний ключ к исполнителю (пользователю)
        Users,                                           // Ссылается на Users
        #id,                                             // На поле id в Users
        onDelete: KeyAction.setNull,                     // При удалении пользователя поле обнуляется (SET NULL)
      )();                                               // Завершение объявления assigneeId
  TextColumn get priority =>                             // Приоритет задачи: low, medium, high, critical
      textEnum<TaskPriority>().withDefault(              // Значение по умолчанию — medium (добавлено в миграции v2)
        Constant(TaskPriority.medium.name),              // Константа 'medium' для миграции и новых записей
      )();                                               // Завершение priority
  TextColumn get status =>                               // Статус задачи: todo, inProgress, done, cancelled
      textEnum<TaskStatus>().withDefault(                // По умолчанию новая задача находится в статусе todo
        Constant(TaskStatus.todo.name),                  // Значение 'todo'
      )();                                               // Завершение status
  DateTimeColumn get deadline => dateTime()();           // Срок завершения задачи (дедлайн)
  DateTimeColumn get createdAt =>                        // Дата и время создания задачи
      dateTime().withDefault(currentDateAndTime)();      // По умолчанию текущее время
  DateTimeColumn get updatedAt =>                        // Дата и время последнего обновления
      dateTime().withDefault(currentDateAndTime)();      // По умолчанию текущее время
  DateTimeColumn get deletedAt =>                        // Поле для Soft Delete (null — активна, иначе дата удаления)
      dateTime().nullable()();                           // Поддержка корзины без физического удаления
}                                                        // Конец таблицы Tasks

// Таблица комментариев к задачам
@DataClassName('CommentEntry')                           // Имя класса сущности комментария
class Comments extends Table {                           // Описание таблицы 'comments'
  IntColumn get id => integer().autoIncrement()();       // Первичный ключ комментария
  TextColumn get content => text().named('text')();      // Содержимое комментария (колонка 'text' в SQLite)
  IntColumn get authorId => integer().references(        // Внешний ключ автора комментария
        Users,                                           // Ссылается на Users
        #id,                                             // На поле id в Users
        onDelete: KeyAction.cascade,                     // Удаление комментариев автора при его удалении
      )();                                               // Завершение authorId
  IntColumn get taskId => integer().references(          // Внешний ключ задачи, к которой оставлен комментарий
        Tasks,                                           // Ссылается на Tasks
        #id,                                             // На поле id в Tasks
        onDelete: KeyAction.cascade,                     // Удаление комментариев при удалении задачи
      )();                                               // Завершение taskId
  DateTimeColumn get createdAt =>                        // Дата и время публикации комментария
      dateTime().withDefault(currentDateAndTime)();      // По умолчанию текущее время
}                                                        // Конец таблицы Comments

// Таблица вложений (файлов), прикрепленных к задаче
@DataClassName('AttachmentEntry')                        // Имя класса сущности вложения
class Attachments extends Table {                        // Описание таблицы 'attachments'
  IntColumn get id => integer().autoIncrement()();       // Первичный ключ вложения
  TextColumn get fileName => text()();                   // Имя файла с расширением (например 'specs.pdf')
  TextColumn get filePath => text()();                   // Локальный путь к файлу на устройстве (без содержимого)
  IntColumn get taskId => integer().references(          // Внешний ключ связанной задачи
        Tasks,                                           // Ссылается на Tasks
        #id,                                             // На поле id в Tasks
        onDelete: KeyAction.cascade,                     // Удаление файлов из БД при удалении задачи
      )();                                               // Завершение taskId
  DateTimeColumn get createdAt =>                        // Дата и время прикрепления файла
      dateTime().withDefault(currentDateAndTime)();      // По умолчанию текущее время
}                                                        // Конец таблицы Attachments

// Таблица аудита и истории изменений задач
@DataClassName('TaskHistoryEntry')                       // Имя сгенерированного класса истории
class TaskHistories extends Table {                      // Описание таблицы 'task_histories'
  IntColumn get id => integer().autoIncrement()();       // Первичный ключ записи истории
  IntColumn get taskId => integer().references(          // Внешний ключ задачи
        Tasks,                                           // Ссылается на Tasks
        #id,                                             // На поле id в Tasks
        onDelete: KeyAction.cascade,                     // Каскадное удаление истории вместе с задачей
      )();                                               // Завершение taskId
  TextColumn get oldStatus => text().nullable()();       // Предыдущий статус задачи (null при первичном создании)
  TextColumn get newStatus => text()();                  // Новый установленный статус задачи
  IntColumn get changedByUserId =>                       // ID пользователя, совершившего изменение
      integer().nullable().references(                   // Внешний ключ на пользователя
        Users,                                           // Ссылается на Users
        #id,                                             // На поле id в Users
        onDelete: KeyAction.setNull,                     // При удалении пользователя связь обнуляется
      )();                                               // Завершение changedByUserId
  TextColumn get details => text().nullable()();         // Дополнительные детали изменения (например, смена исполнителя)
  DateTimeColumn get changedAt =>                        // Дата и точное время фиксации события истории
      dateTime().withDefault(currentDateAndTime)();      // По умолчанию текущее время
}                                                        // Конец таблицы TaskHistories

