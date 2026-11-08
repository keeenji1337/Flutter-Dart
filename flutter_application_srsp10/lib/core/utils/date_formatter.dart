import 'package:intl/intl.dart';                           // Библиотека интернационализации и форматирования дат

// Утилитный класс для единообразного форматирования дат и времени в приложении
class DateFormatter {                                    // Содержит статические методы форматирования
  static final _dateFormat = DateFormat('dd.MM.yyyy');   // Формат короткой даты: день.месяц.год
  static final _dateTimeFormat =                         // Формат полной даты и времени
      DateFormat('dd.MM.yyyy HH:mm');                    // День.месяц.год часы:минуты
  static final _isoDateOnlyFormat =                      // Формат только года, месяца и дня в ISO
      DateFormat('yyyy-MM-dd');                          // Год-месяц-день для группировки дат

  // Форматирование даты без времени (например: 06.11.2026)
  static String formatDate(DateTime? date) {            // Преобразует DateTime в строку даты
    if (date == null) return '—';                        // Если дата null, выводим прочерк
    return _dateFormat.format(date);                     // Форматируем по паттерну dd.MM.yyyy
  }                                                      // Завершение formatDate

  // Форматирование даты со временем (например: 06.11.2026 14:30)
  static String formatDateTime(DateTime? dateTime) {     // Преобразует DateTime в полную строку
    if (dateTime == null) return '—';                    // Прочерк при отсутствии значения
    return _dateTimeFormat.format(dateTime);             // Форматируем с часами и минутами
  }                                                      // Завершение formatDateTime

  // Приведение даты к началу суток (00:00:00.000) для строгого сравнения дедлайнов
  static DateTime toStartOfDay(DateTime date) {          // Сбрасывает время до полуночи
    return DateTime(date.year, date.month, date.day);    // Возвращает чистую календарную дату
  }                                                      // Завершение toStartOfDay

  // Строковый ключ дня в формате YYYY-MM-DD для SQL-фильтрации по дедлайну
  static String toDayKey(DateTime date) {                // Получение ключа дня
    return _isoDateOnlyFormat.format(date);              // Форматируем как YYYY-MM-DD
  }                                                      // Завершение toDayKey
}                                                        // Конец класса DateFormatter
