import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов по значениям
import 'task_priority.dart';                             // Модель приоритетов задач

// Модель статистики выполнения отдельного проекта
class ProjectProgress extends Equatable {                // Хранит процент готовности и метрики проекта
  final int projectId;                                   // Идентификатор проекта
  final String projectName;                              // Наименование проекта
  final int totalTasks;                                  // Общее число активных задач в проекте
  final int completedTasks;                              // Число выполненных задач
  final double completionPercentage;                     // Процент завершенности от 0.0 до 100.0%

  const ProjectProgress({                                // Конструктор прогресса проекта
    required this.projectId,                             // Обязательный ID проекта
    required this.projectName,                           // Обязательное название проекта
    required this.totalTasks,                            // Обязательное общее число задач
    required this.completedTasks,                        // Обязательное количество сделанных задач
    required this.completionPercentage,                  // Обязательный процент прогресса
  });                                                    // Завершение конструктора

  @override                                              // Свойства для сравнения
  List<Object?> get props => [                           // Список полей
        projectId,                                       // ID проекта
        projectName,                                     // Название
        totalTasks,                                      // Всего задач
        completedTasks,                                  // Завершено задач
        completionPercentage,                            // Процент
      ];                                                 // Завершение props
}                                                        // Конец класса ProjectProgress

// Модель статистики распределения задач по конкретному исполнителю
class AssigneeTaskCount extends Equatable {              // Количество задач у пользователя
  final int? userId;                                     // ID пользователя (null — не назначено)
  final String userName;                                 // Имя исполнителя
  final int taskCount;                                   // Количество закрепленных задач

  const AssigneeTaskCount({                              // Конструктор метрики исполнителя
    required this.userId,                                // ID пользователя
    required this.userName,                              // Имя исполнителя
    required this.taskCount,                             // Количество задач
  });                                                    // Завершение конструктора

  @override                                              // Свойства для сравнения
  List<Object?> get props => [userId, userName, taskCount]; // Поля для сравнения
}                                                        // Конец класса AssigneeTaskCount

// Сводная модель аналитических показателей дашборда TaskFlow
class DashboardStats extends Equatable {                 // Главная аналитическая модель дашборда
  final int totalProjects;                               // Общее количество проектов в системе
  final int totalTasks;                                  // Общее количество активных задач
  final int completedTasks;                              // Количество завершенных задач (done)
  final int incompleteTasks;                             // Количество незавершенных задач (todo, inProgress)
  final int overdueTasks;                                // Количество просроченных задач (дедлайн прошел)
  final Map<TaskPriority, int> tasksByPriority;          // Распределение задач по уровням приоритета
  final List<AssigneeTaskCount> tasksByAssignee;         // Распределение задач по исполнителям
  final List<ProjectProgress> projectProgressList;       // Прогресс выполнения каждого проекта

  const DashboardStats({                                 // Главный конструктор аналитики дашборда
    required this.totalProjects,                         // Всего проектов
    required this.totalTasks,                            // Всего задач
    required this.completedTasks,                        // Завершено задач
    required this.incompleteTasks,                       // Незавершено задач
    required this.overdueTasks,                          // Просрочено задач
    required this.tasksByPriority,                       // По приоритетам
    required this.tasksByAssignee,                       // По исполнителям
    required this.projectProgressList,                   // Прогресс проектов
  });                                                    // Завершение конструктора

  // Фабрика для начального пустого состояния дашборда
  factory DashboardStats.empty() {                       // Возвращает объект с нулевыми показателями
    return const DashboardStats(                         // Инициализация нулевой аналитики
      totalProjects: 0,                                  // 0 проектов
      totalTasks: 0,                                     // 0 задач
      completedTasks: 0,                                 // 0 завершенных
      incompleteTasks: 0,                                // 0 незавершенных
      overdueTasks: 0,                                   // 0 просроченных
      tasksByPriority: {},                               // Пустой словарь приоритетов
      tasksByAssignee: [],                               // Пустой список исполнителей
      projectProgressList: [],                           // Пустой список проектов
    );                                                   // Завершение создания пустого объекта
  }                                                      // Завершение фабрики

  @override                                              // Свойства для проверки эквивалентности
  List<Object?> get props => [                           // Список сравниваемых свойств
        totalProjects,                                   // Общее число проектов
        totalTasks,                                      // Общее число задач
        completedTasks,                                  // Завершенные задачи
        incompleteTasks,                                 // Незавершенные задачи
        overdueTasks,                                    // Просроченные задачи
        tasksByPriority,                                 // Карта приоритетов
        tasksByAssignee,                                 // Список по исполнителям
        projectProgressList,                             // Список по проектам
      ];                                                 // Завершение props
}                                                        // Конец класса DashboardStats
