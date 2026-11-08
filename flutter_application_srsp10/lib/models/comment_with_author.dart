import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов по значениям
import '../database/app_database.dart';                  // Сгенерированные сущности Drift базы данных

// Доменная модель комментария с информацией об авторе для отображения в UI
class CommentWithAuthor extends Equatable {              // Модель комментария с именем автора
  final CommentEntry comment;                            // Исходная запись комментария из SQLite
  final String authorName;                               // Имя пользователя-автора комментария
  final String authorEmail;                              // Email автора для дополнительной идентификации

  const CommentWithAuthor({                              // Конструктор модели комментария
    required this.comment,                               // Исходная сущность комментария
    required this.authorName,                            // Имя автора
    required this.authorEmail,                           // Email автора
  });                                                    // Завершение конструктора

  @override                                              // Свойства для сравнения моделей
  List<Object?> get props => [comment, authorName, authorEmail]; // Список полей для сравнения
}                                                        // Конец класса CommentWithAuthor

