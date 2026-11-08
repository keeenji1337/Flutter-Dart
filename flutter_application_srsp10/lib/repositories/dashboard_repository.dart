import '../database/app_database.dart';                  // Основной класс базы данных Drift
import '../models/dashboard_stats.dart';                  // Сводная модель аналитики дашборда

// Репозиторий аналитики и статистики приложения TaskFlow
class DashboardRepository {                              // Класс доступа к аналитическим данным
  final AppDatabase db;                                  // Ссылка на базу данных SQLite / Drift

  DashboardRepository(this.db);                          // Внедрение зависимости AppDatabase через конструктор

  // Разовое получение аналитических показателей дашборда прямыми SQL-запросами к SQLite
  Future<DashboardStats> getStatistics() async {         // Расчет всех метрик через SQL в SQLite
    return await db.getDashboardStatistics();            // Вызов оптимизированного SQL-метода базы данных
  }                                                      // Завершение getStatistics

  // Реактивный поток аналитики дашборда с автоматическим обновлением графиков при изменениях в БД
  Stream<DashboardStats> watchStatistics() {             // Реактивный стрим для мгновенной перерисовки UI
    return db.watchDashboardStatistics();                // Подписка на реактивный стрим базы данных
  }                                                      // Завершение watchStatistics
}                                                        // Конец класса DashboardRepository

