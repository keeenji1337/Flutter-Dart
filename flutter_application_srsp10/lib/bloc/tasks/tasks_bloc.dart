import 'dart:async';                                     // Асинхронные примитивы и подписки на потоки Drift
import 'package:flutter_bloc/flutter_bloc.dart';            // Библиотека Flutter BLoC
import '../../core/errors/exceptions.dart';              // Кастомные исключения доменной области
import '../../models/task_filter.dart';                  // Фильтр задач
import '../../models/task_with_details.dart';             // Модель задачи со связями
import '../../repositories/task_repository.dart';          // Репозиторий задач
import 'tasks_event.dart';                               // Входящие события каталога задач
import 'tasks_state.dart';                               // Состояния каталога задач

// BLoC каталога задач: фильтрация, поиск, сортировка, пагинация, быстрые действия и Undo
class TasksBloc extends Bloc<TasksEvent, TasksState> {   // Класс логики каталога задач
  final TaskRepository taskRepository;                   // Внедренный репозиторий задач
  StreamSubscription? _tasksSubscription;                // Подписка на поток watchTasks()

  TasksBloc({required this.taskRepository})              // Конструктор BLoC с регистрацией событий
      : super(const TasksState(isLoading: true)) {       // Начальное состояние с индикатором загрузки
    on<LoadTasksEvent>(_onLoadTasks);                    // Регистрация загрузки списка
    on<FilterChangedEvent>(_onFilterChanged);            // Регистрация смены фильтра
    on<SearchQueryChangedEvent>(_onSearchQueryChanged);  // Регистрация поиска
    on<NextPageEvent>(_onNextPage);                      // Регистрация перехода вперед по страницам
    on<PreviousPageEvent>(_onPreviousPage);              // Регистрация перехода назад по страницам
    on<CreateTaskEvent>(_onCreateTask);                  // Регистрация создания задачи
    on<QuickChangeStatusEvent>(_onQuickChangeStatus);    // Регистрация быстрой смены статуса
    on<UndoLastStatusEvent>(_onUndoLastStatus);          // Регистрация отмены статуса (Undo)
    on<SoftDeleteTaskEvent>(_onSoftDeleteTask);          // Регистрация отправки в корзину
  }                                                      // Завершение конструктора

  // Подписка на реактивный поток задач из базы данных SQLite с фильтрацией
  // emit.forEach — официальный паттерн flutter_bloc для Drift стримов без риска emit-after-close
  Future<void> _subscribeToTasks(                        // Безопасный метод подписки через Emitter
    Emitter<TasksState> emit,                            // Эмиттер из обработчика события
    TaskFilter filter,                                   // Текущий фильтр для запроса SQLite
  ) async {                                              // Асинхронное тело
    await emit.forEach<List<TaskWithDetails>>(           // Итерация по реактивному потоку БД
      taskRepository.watchTasks(filter),                 // Drift watchTasks с фильтрацией и пагинацией
      onData: (tasks) => state.copyWith(                 // Новое состояние при каждом событии SQLite
        tasks: tasks,                                    // Список задач текущей страницы
        isLoading: false,                                // Сброс индикатора
        clearError: true,                                // Очистка ошибки
      ),                                                 // Завершение onData
      onError: (e, _) => state.copyWith(                 // Состояние ошибки стрима
        isLoading: false,                                // Сброс загрузки
        errorMessage: e.toString(),                      // Текст ошибки
      ),                                                 // Завершение onError
    );                                                   // Завершение emit.forEach
  }                                                      // Конец _subscribeToTasks

  // Обработчик загрузки задач
  Future<void> _onLoadTasks(                             // Инициализация загрузки
    LoadTasksEvent event,                                // Событие
    Emitter<TasksState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    final filter = event.filter ?? state.filter;         // Новый фильтр или текущий
    emit(state.copyWith(filter: filter, isLoading: true)); // Устанавливаем фильтр и загрузку
    await _subscribeToTasks(emit, filter);               // Подключаемся к стриму БД
  }                                                      // Конец _onLoadTasks

  // Обработчик изменения фильтра
  Future<void> _onFilterChanged(                         // Смена фильтра или сортировки
    FilterChangedEvent event,                            // Событие
    Emitter<TasksState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    final filter = event.filter.copyWith(offset: 0);     // Сброс страницы на первую
    emit(state.copyWith(filter: filter, isLoading: true)); // Обновляем фильтр в состоянии
    await _subscribeToTasks(emit, filter);               // Переподписка на новый фильтр
  }                                                      // Конец _onFilterChanged

  // Обработчик ввода поискового запроса
  Future<void> _onSearchQueryChanged(                    // Поиск по названию и описанию
    SearchQueryChangedEvent event,                       // Событие
    Emitter<TasksState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    final filter = state.filter.copyWith(                // Копируем фильтр
      searchQuery: event.query,                          // Новый запрос
      offset: 0,                                         // Сброс пагинации
    );                                                   // Завершение copyWith
    emit(state.copyWith(filter: filter, isLoading: true)); // Обновляем строку поиска
    await _subscribeToTasks(emit, filter);               // Переподписка с условием LIKE
  }                                                      // Конец _onSearchQueryChanged

  // Переход на следующую страницу (пагинация, п. 4.4)
  Future<void> _onNextPage(                              // Следующая страница
    NextPageEvent event,                                 // Событие
    Emitter<TasksState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    if (state.tasks.length < state.filter.limit) return; // Если элементов меньше лимита, страниц больше нет
    final newOffset = state.filter.offset + state.filter.limit; // Смещение вперед
    final filter = state.filter.copyWith(offset: newOffset); // Новый offset
    emit(state.copyWith(filter: filter, isLoading: true)); // Обновление состояния
    await _subscribeToTasks(emit, filter);               // Обновление выборки
  }                                                      // Конец _onNextPage

  // Переход на предыдущую страницу (пагинация)
  Future<void> _onPreviousPage(                          // Предыдущая страница
    PreviousPageEvent event,                             // Событие
    Emitter<TasksState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    if (state.filter.offset <= 0) return;                // Если уже на первой странице, выходим
    final newOffset = (state.filter.offset - state.filter.limit).clamp(0, 9999999); // Смещение назад
    final filter = state.filter.copyWith(offset: newOffset); // Новый offset
    emit(state.copyWith(filter: filter, isLoading: true)); // Обновление состояния
    await _subscribeToTasks(emit, filter);               // Обновление выборки
  }                                                      // Конец _onPreviousPage

  // Обработчик создания задачи
  Future<void> _onCreateTask(                            // Создание новой задачи
    CreateTaskEvent event,                               // Событие создания
    Emitter<TasksState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Прогресс
    try {                                                // Блок проверок и транзакции
      await taskRepository.createTask(                   // Создание задачи через репозиторий
        name: event.name,                                // Имя
        description: event.description,                  // Описание
        projectId: event.projectId,                      // Проект
        assigneeId: event.assigneeId,                    // Исполнитель
        priority: event.priority,                        // Приоритет
        status: event.status,                            // Статус
        deadline: event.deadline,                        // Дедлайн
        creatorUserId: event.creatorUserId,              // Создатель
      );                                                 // Завершение createTask
      emit(state.copyWith(                               // Эмитим успех
        isLoading: false,                                // Сброс индикатора
        successMessage: 'Задача успешно создана!',       // Текст успеха
      ));                                                // Завершение copyWith
    } on TaskFlowException catch (e) {                   // Отлов доменных ошибок (лимит 3 задач, отсутствие проекта и т.д.)
      emit(state.copyWith(isLoading: false, errorMessage: e.message)); // Показ понятной ошибки
    } catch (e) {                                        // Общая ошибка
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка создания задачи: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onCreateTask

  // Обработчик быстрой смены статуса задачи
  Future<void> _onQuickChangeStatus(                     // Смена статуса
    QuickChangeStatusEvent event,                        // Событие
    Emitter<TasksState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Блок транзакции смены статуса
      await taskRepository.updateTaskStatus(             // Смена статуса с сохранением в историю
        taskId: event.taskId,                            // Задача
        newStatus: event.newStatus,                      // Новый статус
        changedByUserId: event.userId,                   // Кто сменил
      );                                                 // Завершение updateTaskStatus
    } catch (e) {                                        // Ошибка
      emit(state.copyWith(errorMessage: 'Ошибка смены статуса: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onQuickChangeStatus

  // Обработчик отмены последнего изменения статуса (Undo, п. 5.2)
  Future<void> _onUndoLastStatus(                        // Отмена статуса
    UndoLastStatusEvent event,                           // Событие Undo
    Emitter<TasksState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Попытка отката
      await taskRepository.undoLastStatusChange(         // Вызов Undo в репозитории
        taskId: event.taskId,                            // Задача
        requestedByUserId: event.userId,                 // Пользователь
      );                                                 // Завершение undoLastStatusChange
      emit(state.copyWith(successMessage: 'Последнее изменение статуса успешно отменено')); // Успех
    } on TaskFlowException catch (e) {                   // Невозможно отменить
      emit(state.copyWith(errorMessage: e.message));     // Эмит сообщения
    } catch (e) {                                        // Общая ошибка
      emit(state.copyWith(errorMessage: 'Ошибка Undo: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onUndoLastStatus

  // Обработчик отправки задачи в корзину (Soft Delete, п. 5.1)
  Future<void> _onSoftDeleteTask(                        // Soft Delete
    SoftDeleteTaskEvent event,                           // Событие
    Emitter<TasksState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Перемещение в корзину
      await taskRepository.softDeleteTask(event.taskId); // Установка deleted_at
      emit(state.copyWith(successMessage: 'Задача перемещена в корзину')); // Успех
    } catch (e) {                                        // Ошибка
      emit(state.copyWith(errorMessage: 'Ошибка удаления: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onSoftDeleteTask

  @override                                              // Очистка ресурсов
  Future<void> close() {                                 // Уничтожение BLoC
    _tasksSubscription?.cancel();                        // Отмена подписки на выборку задач
    return super.close();                                // Родительский close
  }                                                      // Завершение close
}                                                        // Конец класса TasksBloc

