// Перечисление уровней приоритета задач в системе TaskFlow
enum TaskPriority {                                      // Перечисление уровней важности задач
  low,                                                   // Низкий приоритет выполнения
  medium,                                                // Средний (базовый) приоритет выполнения
  high,                                                  // Высокий приоритет выполнения
  critical;                                              // Критический приоритет (наивысшая срочность)

  // Локализованное название приоритета для пользовательского интерфейса
  String get displayName {                               // Геттер читаемого наименования приоритета
    switch (this) {                                      // Сопоставление константы с русским переводом
      case TaskPriority.low:                             // Обработка низкого приоритета
        return 'Низкий';                                 // Человекочитаемый ярлык для low
      case TaskPriority.medium:                          // Обработка среднего приоритета
        return 'Средний';                                // Человекочитаемый ярлык для medium
      case TaskPriority.high:                            // Обработка высокого приоритета
        return 'Высокий';                                // Человекочитаемый ярлык для high
      case TaskPriority.critical:                        // Обработка критического приоритета
        return 'Критический';                            // Человекочитаемый ярлык для critical
    }                                                    // Завершение switch
  }                                                      // Завершение get displayName

  // Весовой коэффициент для удобной программной сортировки
  int get weight {                                       // Числовой вес приоритета от 1 до 4
    switch (this) {                                      // Сопоставление с числовым рангом
      case TaskPriority.low:                             // Минимальный вес
        return 1;                                        // Вес для low
      case TaskPriority.medium:                          // Базовый вес
        return 2;                                        // Вес для medium
      case TaskPriority.high:                            // Повышенный вес
        return 3;                                        // Вес для high
      case TaskPriority.critical:                        // Максимальный вес
        return 4;                                        // Вес для critical
    }                                                    // Завершение switch
  }                                                      // Завершение get weight
}                                                        // Конец TaskPriority
