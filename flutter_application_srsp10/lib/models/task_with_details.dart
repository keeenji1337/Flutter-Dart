import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов по значениям
import '../database/app_database.dart';                  // Сгенерированные сущности Drift базы данных

// Доменная модель задачи со связанными данными проекта и исполнителя
class TaskWithDetails extends Equatable {                // Модель задачи с обогащенным контекстом для UI
  final TaskEntry task;                                  // Исходная запись задачи из SQLite
  final String projectName;                              // Название проекта, к которому относится задача
  final String? assigneeName;                            // Имя назначенного исполнителя (или null)

  const TaskWithDetails({                                // Конструктор обогащенной задачи
    required this.task,                                  // Запись задачи
    required this.projectName,                           // Название проекта
    this.assigneeName,                                   // Имя исполнителя
  });                                                    // Завершение конструктора

  @override                                              // Свойства для сравнения
  List<Object?> get props => [task, projectName, assigneeName]; // Список полей для сравнения
}                                                        // Конец класса TaskWithDetails

