import 'package:equatable/equatable.dart';              // Базовый класс для сравнения событий BLoC

// Базовый класс событий панели статистики
abstract class DashboardEvent extends Equatable {        // Корневой класс событий дашборда
  const DashboardEvent();                                // Базовый конструктор

  @override                                              // Свойства
  List<Object?> get props => [];                         // Пустой список свойств
}                                                        // Конец DashboardEvent

// Событие запуска реактивной подписки на аналитические метрики дашборда
class LoadDashboardEvent extends DashboardEvent {        // Подключение к watchStatistics()
  const LoadDashboardEvent();                            // Конструктор
}                                                        // Конец LoadDashboardEvent

// Событие принудительного ручного пересчета метрик в SQLite
class RefreshDashboardEvent extends DashboardEvent {     // Ручное обновление аналитики
  const RefreshDashboardEvent();                         // Конструктор
}                                                        // Конец RefreshDashboardEvent

