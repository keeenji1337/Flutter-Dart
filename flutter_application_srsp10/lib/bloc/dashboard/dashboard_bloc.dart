import 'dart:async';                                     // Асинхронные примитивы и подписка на поток
import 'package:flutter_bloc/flutter_bloc.dart';            // Библиотека Flutter BLoC
import '../../models/dashboard_stats.dart';                  // Модель DashboardStats
import '../../repositories/dashboard_repository.dart';     // Репозиторий аналитики дашборда
import 'dashboard_event.dart';                           // Входящие события дашборда
import 'dashboard_state.dart';                           // Состояния экрана дашборда

// BLoC панели аналитики: расчет показателей напрямую через SQL-запросы в SQLite (п. 2.7)
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> { // Класс логики дашборда
  final DashboardRepository dashboardRepository;         // Внедренный репозиторий аналитики
  StreamSubscription? _statsSubscription;                // Подписка на реактивный расчет метрик

  DashboardBloc({required this.dashboardRepository})     // Конструктор BLoC
      : super(DashboardState.initial()) {                // Начальное состояние
    on<LoadDashboardEvent>(_onLoadDashboard);            // Регистрация подписки
    on<RefreshDashboardEvent>(_onRefreshDashboard);      // Регистрация ручного обновления
  }                                                      // Завершение конструктора

  // Обработчик подписки на реактивный поток аналитики
  Future<void> _onLoadDashboard(                         // Запуск реактивного стрима
    LoadDashboardEvent event,                            // Событие
    Emitter<DashboardState> emit,                        // Эмиттер
  ) async {                                              // Асинхронное тело
    // emit.forEach — официальный паттерн flutter_bloc для реактивных стримов Drift
    await emit.forEach<DashboardStats>(                  // Безопасная итерация по стриму аналитики
      dashboardRepository.watchStatistics(),             // Реактивный watch() статистики прямыми SQL
      onData: (stats) => state.copyWith(                 // Новое состояние при обновлении метрик
        stats: stats,                                    // Свежая статистика из SQLite
        isLoading: false,                                // Сброс загрузки
        clearError: true,                                // Сброс ошибок
      ),                                                 // Завершение onData
      onError: (e, _) => state.copyWith(                 // Ошибка стрима
        isLoading: false,                                // Сброс загрузки
        errorMessage: e.toString(),                      // Текст ошибки
      ),                                                 // Завершение onError
    );                                                   // Завершение emit.forEach
  }                                                      // Конец _onLoadDashboard

  // Обработчик ручного запроса пересчета аналитики
  Future<void> _onRefreshDashboard(                      // Принудительное обновление
    RefreshDashboardEvent event,                         // Событие
    Emitter<DashboardState> emit,                        // Эмиттер
  ) async {                                              // Асинхронное тело
    emit(state.copyWith(isLoading: true, clearError: true)); // Включение спиннера
    try {                                                // Прямой расчет SQL-запросами
      final stats = await dashboardRepository.getStatistics(); // Запрос в SQLite
      emit(state.copyWith(stats: stats, isLoading: false)); // Эмит данных
    } catch (e) {                                        // Ошибка
      emit(state.copyWith(isLoading: false, errorMessage: 'Ошибка обновления: $e')); // Эмит ошибки
    }                                                    // Завершение catch
  }                                                      // Конец _onRefreshDashboard

  @override                                              // Очистка ресурсов
  Future<void> close() {                                 // Уничтожение BLoC
    _statsSubscription?.cancel();                        // Отмена подписки на статистику
    return super.close();                                // Вызов базового close
  }                                                      // Завершение close
}                                                        // Конец класса DashboardBloc

