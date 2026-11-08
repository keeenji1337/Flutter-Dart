import 'dart:async';                                     // Асинхронные потоки и StreamSubscription
import 'package:flutter_bloc/flutter_bloc.dart';            // Библиотека Flutter BLoC
import '../../models/task_filter.dart';                  // Модель параметров выборки
import '../../models/task_with_details.dart';             // Модель задачи со связями
import '../../repositories/task_repository.dart';          // Репозиторий задач
import 'trash_event.dart';                               // Входящие события корзины
import 'trash_state.dart';                               // Состояния экрана корзины

// BLoC корзины: просмотр удаленных задач, восстановление и окончательное удаление (п. 5.1)
class TrashBloc extends Bloc<TrashEvent, TrashState> {   // Класс логики корзины задач
  final TaskRepository taskRepository;                   // Внедренный репозиторий задач
  StreamSubscription? _trashSubscription;                // Подписка на стрим удаленных задач

  TrashBloc({required this.taskRepository})              // Конструктор BLoC
      : super(const TrashState(isLoading: true)) {       // Начальное состояние с загрузкой
    on<LoadTrashTasksEvent>(_onLoadTrashTasks);          // Регистрация подписки на корзину
    on<RestoreTrashTaskEvent>(_onRestoreTrashTask);      // Регистрация восстановления
    on<HardDeleteTrashTaskEvent>(_onHardDeleteTrashTask);// Регистрация окончательного удаления
  }                                                      // Завершение конструктора

  // Обработчик подписки на удаленные задачи (includeDeleted: true)
  Future<void> _onLoadTrashTasks(                        // Запуск реактивного стрима корзины
    LoadTrashTasksEvent event,                           // Событие
    Emitter<TrashState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    // Фильтр для выборки только удаленных задач из базы SQLite
    const trashFilter = TaskFilter(includeDeleted: true, limit: 100); // Фильтр корзины
    // emit.forEach — официальный паттерн flutter_bloc для реактивных стримов Drift:
    // эмиттер не закрывается до закрытия BLoC, нет risk emit-after-close
    await emit.forEach<List<TaskWithDetails>>(           // Безопасная итерация по стриму корзины
      taskRepository.watchTasks(trashFilter),            // Реактивный стрим удаленных задач Drift
      onData: (tasks) => state.copyWith(                 // Новое состояние при обновлении
        deletedTasks: tasks,                             // Список удаленных задач
        isLoading: false,                                // Сброс загрузки
        clearError: true,                                // Сброс ошибок
      ),                                                 // Завершение onData
      onError: (e, _) => state.copyWith(                 // Состояние ошибки стрима
        isLoading: false,                                // Сброс загрузки
        errorMessage: e.toString(),                      // Текст ошибки
      ),                                                 // Завершение onError
    );                                                   // Завершение emit.forEach
  }                                                      // Конец _onLoadTrashTasks

  // Обработчик восстановления задачи из корзины
  Future<void> _onRestoreTrashTask(                      // Восстановление задачи
    RestoreTrashTaskEvent event,                         // Событие
    Emitter<TrashState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Блок try
      await taskRepository.restoreTask(event.taskId);    // Сброс deleted_at в null
      emit(state.copyWith(successMessage: 'Задача успешно восстановлена!')); // Успех
    } catch (e) {                                        // Ошибка
      emit(state.copyWith(errorMessage: 'Ошибка восстановления: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onRestoreTrashTask

  // Обработчик физического удаления задачи
  Future<void> _onHardDeleteTrashTask(                   // Окончательное удаление
    HardDeleteTrashTaskEvent event,                      // Событие
    Emitter<TrashState> emit,                            // Эмиттер
  ) async {                                              // Асинхронное тело
    try {                                                // Физическое удаление строки
      await taskRepository.hardDeleteTask(event.taskId); // Каскадное удаление из SQLite
      emit(state.copyWith(successMessage: 'Задача окончательно удалена')); // Успех
    } catch (e) {                                        // Ошибка
      emit(state.copyWith(errorMessage: 'Ошибка удаления: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onHardDeleteTrashTask

  @override                                              // Очистка ресурсов
  Future<void> close() {                                 // Уничтожение BLoC
    _trashSubscription?.cancel();                        // Отмена подписки
    return super.close();                                // Родительский close
  }                                                      // Завершение close
}                                                        // Конец класса TrashBloc

