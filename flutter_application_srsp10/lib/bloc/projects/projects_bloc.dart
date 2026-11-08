import 'dart:async';                                     // Асинхронные примитивы и StreamSubscription
import 'package:flutter_bloc/flutter_bloc.dart';            // Библиотека Flutter BLoC
import '../../database/app_database.dart';               // Модель ProjectEntry из Drift БД
import '../../repositories/project_repository.dart';       // Репозиторий проектов
import 'projects_event.dart';                            // События проектов
import 'projects_state.dart';                            // Состояния проектов

// BLoC экрана каталога проектов TaskFlow
class ProjectsBloc extends Bloc<ProjectsEvent, ProjectsState> { // Класс логики каталога проектов
  final ProjectRepository projectRepository;             // Внедренный репозиторий проектов
  StreamSubscription? _projectsSubscription;             // Подписка на поток watchAllProjects()

  ProjectsBloc({required this.projectRepository})        // Конструктор с инициализацией событий
      : super(const ProjectsState(isLoading: true)) {    // Стартовое состояние с активным спиннером
    on<LoadProjectsEvent>(_onLoadProjects);              // Регистрация обработчика подписки
    on<CreateProjectEvent>(_onCreateProject);            // Регистрация обработчика создания
    on<UpdateProjectEvent>(_onUpdateProject);            // Регистрация обработчика редактирования
    on<DeleteProjectEvent>(_onDeleteProject);            // Регистрация обработчика удаления
  }                                                      // Завершение конструктора

  // Подписка на реактивный поток базы данных Drift
  Future<void> _onLoadProjects(                          // Запуск реактивного стрима
    LoadProjectsEvent event,                             // Событие
    Emitter<ProjectsState> emit,                         // Эмиттер
  ) async {                                              // Асинхронное тело
    // emit.forEach — официальный паттерн flutter_bloc для реактивных стримов Drift:
    // эмиттер живет ровно столько, сколько открыт BLoC, исключая emit-after-close краши
    await emit.forEach<List<ProjectEntry>>(              // Безопасная итерация по стриму проектов
      projectRepository.watchAllProjects(),              // Реактивный Drift-стрим таблицы projects
      onData: (projects) => state.copyWith(              // Новое состояние при каждом событии из БД
        projects: projects,                              // Актуальный список проектов
        isLoading: false,                                // Сброс индикатора загрузки
        clearError: true,                                // Сброс ошибки
      ),                                                 // Завершение onData
      onError: (e, _) => state.copyWith(                 // Состояние ошибки стрима
        isLoading: false,                                // Сброс загрузки
        errorMessage: e.toString(),                      // Текст ошибки
      ),                                                 // Завершение onError
    );                                                   // Завершение emit.forEach
  }                                                      // Конец _onLoadProjects

  // Обработчик создания нового проекта
  Future<void> _onCreateProject(                         // Создание проекта
    CreateProjectEvent event,                            // Событие создания
    Emitter<ProjectsState> emit,                         // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Включение спиннера
    try {                                                // Попытка сохранения
      await projectRepository.createProject(             // Вызов метода в репозитории
        name: event.name,                                // Название
        description: event.description,                  // Описание
        completionDate: event.completionDate,            // Дедлайн
        status: event.status,                            // Статус
      );                                                 // Завершение createProject
      emit(state.copyWith(                               // Эмитим успех
        isLoading: false,                                // Сброс индикатора
        successMessage: 'Проект успешно создан!',        // Сообщение об успехе
      ));                                                // Завершение copyWith
    } catch (e) {                                        // Обработка исключения
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка создания: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onCreateProject

  // Обработчик редактирования данных проекта
  Future<void> _onUpdateProject(                         // Обновление проекта
    UpdateProjectEvent event,                            // Событие обновления
    Emitter<ProjectsState> emit,                         // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Запуск прогресса
    try {                                                // Блок try
      await projectRepository.updateProject(             // Обновление в репозитории
        id: event.id,                                    // ID проекта
        name: event.name,                                // Имя
        description: event.description,                  // Описание
        completionDate: event.completionDate,            // Срок
        status: event.status,                            // Статус
      );                                                 // Завершение updateProject
      emit(state.copyWith(                               // Эмитим успех
        isLoading: false,                                // Сброс прогресса
        successMessage: 'Данные проекта обновлены',      // Текст успеха
      ));                                                // Завершение copyWith
    } catch (e) {                                        // Обработка ошибки
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка обновления: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onUpdateProject

  // Обработчик удаления проекта
  Future<void> _onDeleteProject(                         // Удаление проекта
    DeleteProjectEvent event,                            // Событие удаления
    Emitter<ProjectsState> emit,                         // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Индикатор
    try {                                                // Удаление
      await projectRepository.deleteProject(event.id);   // Каскадное удаление проекта в SQLite
      emit(state.copyWith(                               // Эмитим успех
        isLoading: false,                                // Сброс индикатора
        successMessage: 'Проект удален',                 // Текст успеха
      ));                                                // Завершение copyWith
    } catch (e) {                                        // Ошибка удаления
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка удаления: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onDeleteProject

  @override                                              // Очистка ресурсов
  Future<void> close() {                                 // Метод уничтожения BLoC
    _projectsSubscription?.cancel();                     // Отмена подписки на Drift watchAllProjects
    return super.close();                                // Вызов родительского close
  }                                                      // Завершение close
}                                                        // Конец класса ProjectsBloc

