import 'dart:async';                                     // Асинхронные потоки и StreamSubscription
import 'package:flutter_bloc/flutter_bloc.dart';            // Библиотека Flutter BLoC
import '../../core/errors/exceptions.dart';              // Кастомные исключения доменной области
import '../../database/app_database.dart';               // Сущности Drift базы данных
import '../../models/comment_with_author.dart';          // Модель комментария с именем автора
import '../../models/task_history_with_user.dart';      // Модель записи истории с именем пользователя
import '../../repositories/project_repository.dart';       // Репозиторий проектов
import '../../repositories/task_repository.dart';          // Репозиторий задач
import 'task_detail_event.dart';                         // Входящие события экрана задачи
import 'task_detail_state.dart';                         // Состояния экрана задачи

// BLoC детального экрана задачи: управление историей, комментариями, вложениями и исполнителем
class TaskDetailBloc                                     // Класс бизнес-логики детального экрана задачи
    extends Bloc<TaskDetailEvent, TaskDetailState> {     // Наследуется от Bloc
  final TaskRepository taskRepository;                   // Репозиторий задач
  final ProjectRepository projectRepository;             // Репозиторий проектов
  StreamSubscription? _historySubscription;              // Подписка на реактивную историю
  StreamSubscription? _commentsSubscription;             // Подписка на комментарии
  StreamSubscription? _attachmentsSubscription;          // Подписка на файлы

  TaskDetailBloc({                                       // Конструктор BLoC
    required this.taskRepository,                        // Внедрение TaskRepository
    required this.projectRepository,                     // Внедрение ProjectRepository
  }) : super(const TaskDetailState(isLoading: true)) {   // Начальное состояние с загрузкой
    on<LoadTaskDetailEvent>(_onLoadTaskDetail);          // Регистрация открытия экрана
    on<ChangeTaskStatusEvent>(_onChangeTaskStatus);      // Регистрация смены статуса
    on<ReassignTaskEvent>(_onReassignTask);              // Регистрация переназначения
    on<UpdateTaskInfoEvent>(_onUpdateTaskInfo);          // Регистрация обновления описания
    on<AddCommentEvent>(_onAddComment);                  // Регистрация добавления комментария
    on<DeleteCommentEvent>(_onDeleteComment);            // Регистрация удаления комментария
    on<AddAttachmentEvent>(_onAddAttachment);            // Регистрация добавления файла
    on<DeleteAttachmentEvent>(_onDeleteAttachment);      // Регистрация удаления файла
    on<UndoDetailStatusEvent>(_onUndoDetailStatus);      // Регистрация отката статуса
    on<_InternalUpdateHistoryEvent>(_onInternalUpdateHistory); // Регистрация обновления истории
    on<_InternalUpdateCommentsEvent>(_onInternalUpdateComments); // Регистрация обновления комментариев
    on<_InternalUpdateAttachmentsEvent>(_onInternalUpdateAttachments); // Регистрация обновления вложений
  }                                                      // Завершение конструктора

  // Обработчики внутренних событий реактивных потоков
  void _onInternalUpdateHistory(_InternalUpdateHistoryEvent event, Emitter<TaskDetailState> emit) { // История
    emit(state.copyWith(history: event.history));        // Эмитим обновленный список истории
  }                                                      // Конец _onInternalUpdateHistory

  void _onInternalUpdateComments(_InternalUpdateCommentsEvent event, Emitter<TaskDetailState> emit) { // Комментарии
    emit(state.copyWith(comments: event.comments));      // Эмитим обновленный список комментариев
  }                                                      // Конец _onInternalUpdateComments

  void _onInternalUpdateAttachments(_InternalUpdateAttachmentsEvent event, Emitter<TaskDetailState> emit) { // Файлы
    emit(state.copyWith(attachments: event.attachments)); // Эмитим обновленный список вложений
  }                                                      // Конец _onInternalUpdateAttachments

  // Обработчик открытия экрана задачи и связывания реактивных потоков
  Future<void> _onLoadTaskDetail(                        // Загрузка деталей задачи
    LoadTaskDetailEvent event,                           // Событие
    Emitter<TaskDetailState> emit,                       // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Загрузка
    try {                                                // Блок try
      final task = await taskRepository.getTaskById(event.taskId); // Запрос задачи из SQLite
      if (task == null) {                                // Если не найдена
        emit(state.copyWith(isLoading: false, errorMessage: 'Задача не найдена')); // Ошибка
        return;                                          // Выход
      }                                                  // Конец проверки

      // Получаем участников проекта для выпадающего списка переназначения исполнителя
      final members = await projectRepository.getProjectMembers(task.task.projectId); // Участники

      // Отменяем старые подписки
      await _historySubscription?.cancel();              // Отмена истории
      await _commentsSubscription?.cancel();             // Отмена комментариев
      await _attachmentsSubscription?.cancel();          // Отмена файлов

      // Подписка на историю задачи
      _historySubscription = taskRepository.watchTaskHistory(event.taskId).listen((history) { // Аудит
        add(_InternalUpdateHistoryEvent(history));       // Внутреннее обновление
      });                                                // Завершение listen

      // Подписка на комментарии задачи
      _commentsSubscription = taskRepository.watchCommentsForTask(event.taskId).listen((comments) { // Комментарии
        add(_InternalUpdateCommentsEvent(comments));     // Внутреннее обновление
      });                                                // Завершение listen

      // Подписка на вложения задачи
      _attachmentsSubscription = taskRepository.watchAttachmentsForTask(event.taskId).listen((attachments) { // Файлы
        add(_InternalUpdateAttachmentsEvent(attachments)); // Внутреннее обновление
      });                                                // Завершение listen

      emit(state.copyWith(                               // Эмитим начальное состояние
        task: task,                                      // Задача
        projectMembers: members,                         // Участники команды
        isLoading: false,                                // Сброс индикатора
      ));                                                // Завершение copyWith
    } catch (e) {                                        // Обработка сбоя
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка загрузки: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onLoadTaskDetail

  // Обработчик смены статуса задачи
  Future<void> _onChangeTaskStatus(                      // Смена статуса
    ChangeTaskStatusEvent event,                         // Событие
    Emitter<TaskDetailState> emit,                       // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Транзакция смены статуса
      await taskRepository.updateTaskStatus(             // Обновление в БД
        taskId: event.taskId,                            // Задача
        newStatus: event.newStatus,                      // Новый статус
        changedByUserId: event.userId,                   // Автор изменения
      );                                                 // Завершение updateTaskStatus
      final updatedTask = await taskRepository.getTaskById(event.taskId); // Свежая задача
      emit(state.copyWith(task: updatedTask));           // Обновление в состоянии
    } catch (e) {                                        // Ошибка
      emit(state.copyWith(errorMessage: 'Ошибка смены статуса: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onChangeTaskStatus

  // Обработчик переназначения исполнителя
  Future<void> _onReassignTask(                          // Переназначение
    ReassignTaskEvent event,                             // Событие
    Emitter<TaskDetailState> emit,                       // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Атомарная транзакция переназначения
      await taskRepository.reassignTask(                 // Вызов метода репозитория
        taskId: event.taskId,                            // Задача
        newAssigneeId: event.newAssigneeId,              // Новый исполнитель
        changedByUserId: event.userId,                   // Кто изменил
      );                                                 // Завершение reassignTask
      final updatedTask = await taskRepository.getTaskById(event.taskId); // Свежая задача
      emit(state.copyWith(                               // Эмитим обновленную задачу
        task: updatedTask,                               // Новая задача
        successMessage: 'Исполнитель успешно обновлен',  // Успех
      ));                                                // Завершение copyWith
    } on TaskFlowException catch (e) {                   // Отлов ошибок валидации (лимит 3 задач, не в проекте)
      emit(state.copyWith(errorMessage: e.message));     // Эмит понятного сообщения
    } catch (e) {                                        // Общая ошибка
      emit(state.copyWith(errorMessage: 'Ошибка назначения: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onReassignTask

  // Обработчик обновления текстовых полей задачи
  Future<void> _onUpdateTaskInfo(                        // Обновление инфо
    UpdateTaskInfoEvent event,                           // Событие
    Emitter<TaskDetailState> emit,                       // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Блок try
      await taskRepository.updateTaskDetails(            // Обновление в репозитории
        id: event.taskId,                                // ID задачи
        name: event.name,                                // Название
        description: event.description,                  // Описание
        priority: event.priority,                        // Приоритет
        deadline: event.deadline,                        // Дедлайн
      );                                                 // Завершение updateTaskDetails
      final updatedTask = await taskRepository.getTaskById(event.taskId); // Свежая задача
      emit(state.copyWith(                               // Эмитим обновление
        task: updatedTask,                               // Обновленная задача
        successMessage: 'Данные задачи обновлены',       // Текст успеха
      ));                                                // Завершение copyWith
    } on TaskFlowException catch (e) {                   // Доменные ошибки
      emit(state.copyWith(errorMessage: e.message));     // Эмит ошибки
    } catch (e) {                                        // Общая ошибка
      emit(state.copyWith(errorMessage: 'Ошибка обновления: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onUpdateTaskInfo

  // Обработчик добавления комментария
  Future<void> _onAddComment(                            // Добавление комментария
    AddCommentEvent event,                               // Событие
    Emitter<TaskDetailState> emit,                       // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Блок добавления
      await taskRepository.addComment(                   // Вызов метода репозитория
        taskId: event.taskId,                            // Задача
        authorId: event.authorId,                        // Автор
        text: event.text,                                // Текст
      );                                                 // Завершение addComment
    } on TaskFlowException catch (e) {                   // Доменные исключения
      emit(state.copyWith(errorMessage: e.message));     // Эмит ошибки
    } catch (e) {                                        // Общая ошибка
      emit(state.copyWith(errorMessage: 'Ошибка добавления комментария: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onAddComment

  // Обработчик удаления комментария
  Future<void> _onDeleteComment(                         // Удаление комментария
    DeleteCommentEvent event,                            // Событие
    Emitter<TaskDetailState> emit,                       // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Проверка авторства
      await taskRepository.deleteComment(                // Удаление комментария
        commentId: event.commentId,                      // ID комментария
        currentUserId: event.currentUserId,              // ID текущего пользователя
      );                                                 // Завершение deleteComment
    } on TaskFlowException catch (e) {                   // UnauthorizedCommentDeleteException (п. 2.5)
      emit(state.copyWith(errorMessage: e.message));     // Показ сообщения о запрете удаления чужого комментария
    } catch (e) {                                        // Общая ошибка
      emit(state.copyWith(errorMessage: 'Ошибка удаления комментария: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onDeleteComment

  // Обработчик прикрепления файла
  Future<void> _onAddAttachment(                         // Добавление файла
    AddAttachmentEvent event,                            // Событие
    Emitter<TaskDetailState> emit,                       // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Сохранение пути
      await taskRepository.addAttachment(                // Вызов репозитория
        taskId: event.taskId,                            // Задача
        fileName: event.fileName,                        // Имя файла
        filePath: event.filePath,                        // Локальный путь
      );                                                 // Завершение addAttachment
    } catch (e) {                                        // Ошибка
      emit(state.copyWith(errorMessage: 'Ошибка добавления вложения: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onAddAttachment

  // Обработчик удаления вложения
  Future<void> _onDeleteAttachment(                      // Удаление файла
    DeleteAttachmentEvent event,                         // Событие
    Emitter<TaskDetailState> emit,                       // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Удаление
      await taskRepository.deleteAttachment(event.attachmentId); // Удаление файла из БД
    } catch (e) {                                        // Ошибка
      emit(state.copyWith(errorMessage: 'Ошибка удаления вложения: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onDeleteAttachment

  // Обработчик отмены последнего изменения статуса (Undo)
  Future<void> _onUndoDetailStatus(                      // Отмена статуса в деталях
    UndoDetailStatusEvent event,                         // Событие
    Emitter<TaskDetailState> emit,                       // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Попытка отката
      await taskRepository.undoLastStatusChange(         // Откат статуса
        taskId: event.taskId,                            // Задача
        requestedByUserId: event.userId,                 // Пользователь
      );                                                 // Завершение undoLastStatusChange
      final updatedTask = await taskRepository.getTaskById(event.taskId); // Свежая задача
      emit(state.copyWith(                               // Эмитим откат
        task: updatedTask,                               // Обновленная задача
        successMessage: 'Изменение статуса успешно отменено', // Сообщение
      ));                                                // Завершение copyWith
    } on TaskFlowException catch (e) {                   // Невозможно отменить
      emit(state.copyWith(errorMessage: e.message));     // Эмит ошибки
    } catch (e) {                                        // Общая ошибка
      emit(state.copyWith(errorMessage: 'Ошибка Undo: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onUndoDetailStatus

  @override                                              // Очистка ресурсов
  Future<void> close() {                                 // Уничтожение BLoC
    _historySubscription?.cancel();                      // Отмена подписки на историю
    _commentsSubscription?.cancel();                     // Отмена подписки на комментарии
    _attachmentsSubscription?.cancel();                  // Отмена подписки на файлы
    return super.close();                                // Вызов базового close
  }                                                      // Завершение close
}                                                        // Конец класса TaskDetailBloc

// Внутренние приватные события для передачи данных из стримов в BLoC
class _InternalUpdateHistoryEvent extends TaskDetailEvent { // Внутреннее событие обновления истории
  final List<TaskHistoryWithUser> history;               // Список истории
  const _InternalUpdateHistoryEvent(this.history);       // Конструктор
  @override List<Object?> get props => [history];        // Props
}                                                        // Конец _InternalUpdateHistoryEvent

class _InternalUpdateCommentsEvent extends TaskDetailEvent { // Внутреннее событие обновления комментариев
  final List<CommentWithAuthor> comments;                // Список комментариев
  const _InternalUpdateCommentsEvent(this.comments);     // Конструктор
  @override List<Object?> get props => [comments];       // Props
}                                                        // Конец _InternalUpdateCommentsEvent

class _InternalUpdateAttachmentsEvent extends TaskDetailEvent { // Внутреннее событие обновления вложений
  final List<AttachmentEntry> attachments;               // Список вложений
  const _InternalUpdateAttachmentsEvent(this.attachments); // Конструктор
  @override List<Object?> get props => [attachments];    // Props
}                                                        // Конец _InternalUpdateAttachmentsEvent

