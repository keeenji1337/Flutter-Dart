import 'package:equatable/equatable.dart';              // Базовый класс для сравнения состояний BLoC
import '../../database/app_database.dart';               // Сущности Drift базы данных

// Состояние экрана управления пользователями
class UsersState extends Equatable {                     // Неизменяемое состояние BLoC пользователей
  final List<UserEntry> users;                           // Список пользователей из базы данных SQLite
  final bool isLoading;                                  // Флаг фоновой загрузки или выполнения операции
  final String? errorMessage;                            // Сообщение об ошибке (например, нарушение уникальности)
  final String? successMessage;                          // Сообщение об успешном выполнении действия

  const UsersState({                                     // Конструктор состояния
    this.users = const [],                               // По умолчанию пустой список
    this.isLoading = false,                              // По умолчанию не загружается
    this.errorMessage,                                   // Ошибка отсутствует
    this.successMessage,                                 // Успех отсутствует
  });                                                    // Завершение конструктора

  // Метод копирования с частичным обновлением полей состояния
  UsersState copyWith({                                  // Создает новый экземпляр состояния
    List<UserEntry>? users,                              // Новый список пользователей
    bool? isLoading,                                     // Новый флаг загрузки
    String? errorMessage,                                // Новая ошибка
    bool clearError = false,                             // Флаг сброса ошибки
    String? successMessage,                              // Новое сообщение успеха
    bool clearSuccess = false,                           // Флаг сброса сообщения успеха
  }) {                                                   // Тело copyWith
    return UsersState(                                   // Возврат обновленного состояния
      users: users ?? this.users,                        // Сохраняем или обновляем пользователей
      isLoading: isLoading ?? this.isLoading,            // Обновляем флаг загрузки
      errorMessage:                                      // Обновляем ошибку
          clearError ? null : (errorMessage ?? this.errorMessage), // Сброс или сохранение
      successMessage:                                    // Обновляем успех
          clearSuccess ? null : (successMessage ?? this.successMessage), // Сброс или сохранение
    );                                                   // Завершение создания
  }                                                      // Завершение copyWith

  @override                                              // Свойства для сравнения состояний
  List<Object?> get props => [users, isLoading, errorMessage, successMessage]; // Список полей
}                                                        // Конец класса UsersState

