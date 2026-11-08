import 'dart:async';                                     // Асинхронные примитивы и подписки на стримы
import 'package:flutter_bloc/flutter_bloc.dart';            // Библиотека управления состоянием BLoC
import '../../core/errors/exceptions.dart';              // Кастомные исключения доменной области
import '../../database/app_database.dart';               // Модель UserEntry из Drift базы данных
import '../../repositories/user_repository.dart';          // Репозиторий доступа к пользователям
import 'users_event.dart';                               // Входящие события BLoC
import 'users_state.dart';                               // Состояния BLoC

// BLoC для управления списком пользователей, созданием, редактированием и удалением
class UsersBloc extends Bloc<UsersEvent, UsersState> {   // Наследуется от Bloc с привязкой событий и состояний
  final UserRepository userRepository;                   // Внедренный репозиторий пользователей
  StreamSubscription? _usersSubscription;                // Подписка на реактивный поток базы данных Drift

  UsersBloc({required this.userRepository})              // Конструктор BLoC с регистрацией обработчиков
      : super(const UsersState(isLoading: true)) {       // Начальное состояние с активной загрузкой
    on<LoadUsersEvent>(_onLoadUsers);                    // Регистрация обработчика загрузки списка
    on<CreateUserEvent>(_onCreateUser);                  // Регистрация обработчика создания
    on<UpdateUserEvent>(_onUpdateUser);                  // Регистрация обработчика обновления
    on<DeleteUserEvent>(_onDeleteUser);                  // Регистрация обработчика удаления
  }                                                      // Завершение конструктора

  // Обработчик события запуска реактивного прослушивания пользователей
  Future<void> _onLoadUsers(                             // Подключается к Drift watchAllUsers()
    LoadUsersEvent event,                                // Событие загрузки
    Emitter<UsersState> emit,                            // Эмиттер новых состояний
  ) async {                                              // Асинхронное тело метода
    // emit.forEach — официальный паттерн flutter_bloc для реактивных стримов Drift:
    // эмиттер закрывается вместе с BLoC, исключая emit-after-close краши
    await emit.forEach<List<UserEntry>>(                 // Безопасная итерация по стриму БД
      userRepository.watchAllUsers(),                    // Реактивный Drift-стрим пользователей SQLite
      onData: (users) => state.copyWith(                 // Новое состояние при каждом обновлении БД
        users: users,                                    // Свежий список пользователей
        isLoading: false,                                // Загрузка завершена
        clearError: true,                                // Сброс ошибок
      ),                                                 // Завершение onData
      onError: (e, _) => state.copyWith(                 // Новое состояние при ошибке стрима
        isLoading: false,                                // Сброс загрузки
        errorMessage: e.toString(),                      // Текст ошибки
      ),                                                 // Завершение onError
    );                                                   // Завершение emit.forEach
  }                                                      // Конец _onLoadUsers

  // Обработчик создания пользователя
  Future<void> _onCreateUser(                            // Обработка создания учетной записи
    CreateUserEvent event,                               // Событие создания
    Emitter<UsersState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Показываем индикатор прогресса
    try {                                                // Блок отлова исключений
      await userRepository.createUser(                   // Вызов метода создания в репозитории
        name: event.name,                                // Передача имени
        email: event.email,                              // Передача email
        registrationDate: event.registrationDate,        // Дата регистрации
      );                                                 // Завершение createUser
      emit(state.copyWith(                               // Эмитим успех
        isLoading: false,                                // Сброс индикатора
        successMessage: 'Пользователь успешно создан!',  // Текст успешного создания
      ));                                                // Завершение copyWith
    } on TaskFlowException catch (e) {                   // Отлов доменных ошибок (например DuplicateEmailException)
      emit(state.copyWith(isLoading: false, errorMessage: e.message)); // Эмитим бизнес-ошибку
    } catch (e) {                                        // Прочие непредвиденные сбои
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка создания: $e')); // Эмитим общую ошибку
    }                                                    // Завершение catch
  }                                                      // Конец _onCreateUser

  // Обработчик обновления пользователя
  Future<void> _onUpdateUser(                            // Редактирование профиля
    UpdateUserEvent event,                               // Событие редактирования
    Emitter<UsersState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Установка загрузки
    try {                                                // Перехват исключений
      await userRepository.updateUser(                   // Вызов метода обновления в репозитории
        id: event.id,                                    // ID пользователя
        name: event.name,                                // Новое имя
        email: event.email,                              // Новый email
      );                                                 // Завершение updateUser
      emit(state.copyWith(                               // Эмитим успешное обновление
        isLoading: false,                                // Сброс индикатора
        successMessage: 'Данные пользователя обновлены', // Текст успеха
      ));                                                // Завершение copyWith
    } on TaskFlowException catch (e) {                   // Бизнес-ошибки уникальности
      emit(state.copyWith(isLoading: false, errorMessage: e.message)); // Эмитим ошибку валидации
    } catch (e) {                                        // Общие ошибки
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка обновления: $e')); // Эмитим ошибку
    }                                                    // Завершение catch
  }                                                      // Конец _onUpdateUser

  // Обработчик удаления пользователя
  Future<void> _onDeleteUser(                            // Удаление учетной записи
    DeleteUserEvent event,                               // Событие удаления
    Emitter<UsersState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Включаем спиннер
    try {                                                // Проверка ограничений в репозитории
      await userRepository.deleteUser(event.id);         // Попытка удаления
      emit(state.copyWith(                               // Эмитим успех
        isLoading: false,                                // Завершение операции
        successMessage: 'Пользователь удален',           // Текст успеха
      ));                                                // Завершение copyWith
    } on TaskFlowException catch (e) {                   // Отлов запрета удаления (UserHasActiveTasksException)
      emit(state.copyWith(isLoading: false, errorMessage: e.message)); // Показ предупреждения
    } catch (e) {                                        // Общая ошибка
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка удаления: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onDeleteUser

  @override                                              // Освобождение ресурсов при закрытии BLoC
  Future<void> close() {                                 // Метод уничтожения компонента
    _usersSubscription?.cancel();                        // Отмена реактивной подписки на базу данных
    return super.close();                                // Вызов базового метода
  }                                                      // Завершение close
}                                                        // Конец класса UsersBloc

