import 'package:equatable/equatable.dart';              // Базовый класс для сравнения событий BLoC

// Базовый абстрактный класс событий управления пользователями
abstract class UsersEvent extends Equatable {            // Корневое событие для UsersBloc
  const UsersEvent();                                    // Конструктор базового события

  @override                                              // Свойства события для сравнения
  List<Object?> get props => [];                         // Пустой список по умолчанию
}                                                        // Конец UsersEvent

// Событие инициализации подписки на реактивный список пользователей
class LoadUsersEvent extends UsersEvent {                // Запускает стрим watchAllUsers()
  const LoadUsersEvent();                                // Конструктор события загрузки
}                                                        // Конец LoadUsersEvent

// Событие создания нового пользователя
class CreateUserEvent extends UsersEvent {               // Передает данные новой учетной записи
  final String name;                                     // Имя пользователя
  final String email;                                    // Email
  final DateTime? registrationDate;                      // Дата регистрации

  const CreateUserEvent({                                // Конструктор создания пользователя
    required this.name,                                  // Обязательное имя
    required this.email,                                 // Обязательный email
    this.registrationDate,                               // Дата регистрации
  });                                                    // Завершение конструктора

  @override                                              // Свойства для сравнения
  List<Object?> get props => [name, email, registrationDate]; // Список полей
}                                                        // Конец CreateUserEvent

// Событие редактирования данных существующего пользователя
class UpdateUserEvent extends UsersEvent {               // Обновляет профиль пользователя
  final int id;                                          // ID пользователя
  final String name;                                     // Новое имя
  final String email;                                    // Новый email

  const UpdateUserEvent({                                // Конструктор обновления
    required this.id,                                    // ID
    required this.name,                                  // Имя
    required this.email,                                 // Email
  });                                                    // Завершение конструктора

  @override                                              // Свойства
  List<Object?> get props => [id, name, email];          // Список полей
}                                                        // Конец UpdateUserEvent

// Событие удаления пользователя
class DeleteUserEvent extends UsersEvent {               // Запрос удаления пользователя
  final int id;                                          // ID удаляемого пользователя

  const DeleteUserEvent(this.id);                        // Конструктор удаления

  @override                                              // Свойства
  List<Object?> get props => [id];                       // Сравнение по ID
}                                                        // Конец DeleteUserEvent

