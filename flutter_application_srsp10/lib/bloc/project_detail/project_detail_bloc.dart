import 'dart:async';                                     // Асинхронные потоки и StreamSubscription
import 'package:flutter_bloc/flutter_bloc.dart';            // Библиотека Flutter BLoC
import '../../core/errors/exceptions.dart';              // Кастомные исключения целостности
import '../../models/project_member_with_user.dart';      // Модель участника со связью с пользователем
import '../../repositories/project_repository.dart';       // Репозиторий проектов
import '../../repositories/user_repository.dart';          // Репозиторий пользователей
import 'project_detail_event.dart';                      // Входящие события экрана проекта
import 'project_detail_state.dart';                      // Состояния детального экрана проекта

// BLoC детального экрана проекта: состав команды, назначение ролей и добавление участников
class ProjectDetailBloc                                  // Класс бизнес-логики проектной команды
    extends Bloc<ProjectDetailEvent, ProjectDetailState> { // Привязка событий и состояний
  final ProjectRepository projectRepository;             // Репозиторий проектов
  final UserRepository userRepository;                   // Репозиторий пользователей
  StreamSubscription? _membersSubscription;              // Подписка на реактивный стрим участников

  ProjectDetailBloc({                                    // Конструктор BLoC
    required this.projectRepository,                     // Внедрение репозитория проектов
    required this.userRepository,                        // Внедрение репозитория пользователей
  }) : super(const ProjectDetailState(isLoading: true)) {// Стартовое состояние с индикатором загрузки
    on<LoadProjectDetailEvent>(_onLoadProjectDetail);    // Регистрация обработчика открытия экрана
    on<AddMemberEvent>(_onAddMember);                    // Регистрация добавления участника
    on<RemoveMemberEvent>(_onRemoveMember);              // Регистрация исключения участника
    on<UpdateMemberRoleEvent>(_onUpdateMemberRole);      // Регистрация обновления роли
  }                                                      // Завершение конструктора

  // Обработчик загрузки данных проекта и подписки на участников
  Future<void> _onLoadProjectDetail(                     // Загрузка деталей проекта
    LoadProjectDetailEvent event,                        // Событие
    Emitter<ProjectDetailState> emit,                    // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Включение индикатора
    try {                                                // Блок try
      final project = await projectRepository.getProjectById(event.projectId); // Получаем проект из SQLite
      final allUsers = await userRepository.getAllUsers(); // Получаем всех пользователей для выпадающего списка
      emit(state.copyWith(project: project, allUsers: allUsers)); // Сохраняем проект и юзеров

      // emit.forEach — официальный паттерн flutter_bloc для реактивных стримов Drift
      await emit.forEach<List<ProjectMemberWithUser>>(   // Безопасная итерация по стриму участников
        projectRepository.watchProjectMembers(event.projectId), // Реактивный watch() по ID проекта
        onData: (members) => state.copyWith(             // Обновление состояния участников
          members: members,                              // Свежие участники с ролями
          isLoading: false,                              // Сброс загрузки
          clearError: true,                              // Сброс ошибок
        ),                                               // Завершение onData
        onError: (e, _) => state.copyWith(               // Обработка ошибок стрима
          isLoading: false,                              // Сброс загрузки
          errorMessage: e.toString(),                    // Текст ошибки
        ),                                               // Завершение onError
      );                                                 // Завершение emit.forEach
    } catch (e) {                                        // Обработка ошибки загрузки
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка загрузки: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onLoadProjectDetail

  // Обработчик добавления участника в проект
  Future<void> _onAddMember(                             // Добавление в команду
    AddMemberEvent event,                                // Событие добавления
    Emitter<ProjectDetailState> emit,                    // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Включаем прогресс
    try {                                                // Попытка добавления
      await projectRepository.addMemberToProject(        // Вызов метода репозитория
        projectId: event.projectId,                      // ID проекта
        userId: event.userId,                            // ID пользователя
        role: event.role,                                // Назначаемая роль
      );                                                 // Завершение addMemberToProject
      emit(state.copyWith(                               // Эмитим успех
        isLoading: false,                                // Сброс индикатора
        successMessage: 'Участник успешно добавлен в проект', // Сообщение успеха
      ));                                                // Завершение copyWith
    } on TaskFlowException catch (e) {                   // Отлов DuplicateProjectMemberException (п. 5.4)
      emit(state.copyWith(isLoading: false, errorMessage: e.message)); // Показ предупреждения
    } catch (e) {                                        // Общая ошибка
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка добавления: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onAddMember

  // Обработчик удаления участника из проекта
  Future<void> _onRemoveMember(                          // Исключение из команды
    RemoveMemberEvent event,                             // Событие удаления
    Emitter<ProjectDetailState> emit,                    // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Прогресс
    try {                                                // Блок try
      await projectRepository.removeMemberFromProject(   // Вызов репозитория
        projectId: event.projectId,                      // Проект
        userId: event.userId,                            // Пользователь
      );                                                 // Завершение removeMemberFromProject
      emit(state.copyWith(                               // Эмитим успех
        isLoading: false,                                // Сброс прогресса
        successMessage: 'Участник удален из проекта',    // Текст успеха
      ));                                                // Завершение copyWith
    } catch (e) {                                        // Обработка ошибки
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка удаления: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onRemoveMember

  // Обработчик изменения роли участника в команде
  Future<void> _onUpdateMemberRole(                      // Смена роли
    UpdateMemberRoleEvent event,                         // Событие смены роли
    Emitter<ProjectDetailState> emit,                    // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Прогресс
    try {                                                // Блок try
      await projectRepository.updateMemberRole(          // Вызов обновления роли
        projectId: event.projectId,                      // Проект
        userId: event.userId,                            // Пользователь
        newRole: event.newRole,                          // Новая роль
      );                                                 // Завершение updateMemberRole
      emit(state.copyWith(                               // Эмитим успех
        isLoading: false,                                // Сброс
        successMessage: 'Роль участника обновлена',      // Текст успеха
      ));                                                // Завершение copyWith
    } catch (e) {                                        // Ошибка
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка обновления роли: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onUpdateMemberRole

  @override                                              // Очистка ресурсов
  Future<void> close() {                                 // Уничтожение BLoC
    _membersSubscription?.cancel();                      // Отмена подписки на участников проекта
    return super.close();                                // Вызов базового close
  }                                                      // Завершение close
}                                                        // Конец класса ProjectDetailBloc

