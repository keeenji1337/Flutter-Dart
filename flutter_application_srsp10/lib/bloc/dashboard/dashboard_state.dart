import 'package:equatable/equatable.dart';              // Базовый класс для сравнения объектов состояния
import '../../models/dashboard_stats.dart';              // Модель аналитики дашборда

// Состояние аналитической панели дашборда
class DashboardState extends Equatable {                 // Неизменяемое состояние экрана дашборда
  final DashboardStats stats;                            // Вычисленная сводная статистика из SQLite
  final bool isLoading;                                  // Индикатор пересчета метрик
  final String? errorMessage;                            // Описание ошибки при сбое расчета

  const DashboardState({                                 // Конструктор состояния
    required this.stats,                                 // Обязательный объект статистики
    this.isLoading = false,                              // Загрузка
    this.errorMessage,                                   // Ошибка
  });                                                    // Завершение конструктора

  // Фабрика начального пустого состояния
  factory DashboardState.initial() {                     // Создает начальное состояние
    return DashboardState(                               // Конструктор
      stats: DashboardStats.empty(),                     // Пустая статистика
      isLoading: true,                                   // Активная загрузка
    );                                                   // Завершение создания
  }                                                      // Завершение initial

  // Создание нового экземпляра состояния с обновлением полей
  DashboardState copyWith({                              // Метод copyWith
    DashboardStats? stats,                               // Новая статистика
    bool? isLoading,                                     // Флаг загрузки
    String? errorMessage,                                // Ошибка
    bool clearError = false,                             // Сброс ошибки
  }) {                                                   // Тело copyWith
    return DashboardState(                               // Возврат нового состояния
      stats: stats ?? this.stats,                        // Сохраняем или обновляем статистику
      isLoading: isLoading ?? this.isLoading,            // Обновляем флаг
      errorMessage:                                      // Обновляем ошибку
          clearError ? null : (errorMessage ?? this.errorMessage), // Сброс или сохранение
    );                                                   // Завершение создания
  }                                                      // Завершение copyWith

  @override                                              // Свойства для сравнения
  List<Object?> get props => [stats, isLoading, errorMessage]; // Список полей
}                                                        // Конец класса DashboardState

