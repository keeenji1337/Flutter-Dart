import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов по значениям
import '../database/app_database.dart';                  // Сгенерированные сущности Drift базы данных

// Доменная модель записи истории с именем пользователя, совершившего изменение
class TaskHistoryWithUser extends Equatable {            // Модель истории с данными пользователя
  final TaskHistoryEntry history;                        // Исходная запись истории из базы данных
  final String userName;                                 // Имя пользователя, выполнившего действие

  const TaskHistoryWithUser({                            // Конструктор записи истории
    required this.history,                               // Запись аудита
    required this.userName,                              // Имя пользователя
  });                                                    // Завершение конструктора

  @override                                              // Свойства для сравнения
  List<Object?> get props => [history, userName];        // Список сравниваемых свойств
}                                                        // Конец класса TaskHistoryWithUser

