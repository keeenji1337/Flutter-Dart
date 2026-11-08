// Перечисление состояний жизненного цикла проекта
enum ProjectStatus {                                     // Перечисление статусов проекта
  active,                                                // Проект в активной разработке
  completed,                                             // Проект успешно завершен
  archived;                                              // Проект перенесен в архив

  // Локализованное название статуса проекта для отображения
  String get displayName {                               // Геттер русского наименования статуса проекта
    switch (this) {                                      // Сопоставление константы с локализованной строкой
      case ProjectStatus.active:                         // Активный статус
        return 'Активный';                               // Русское обозначение для active
      case ProjectStatus.completed:                      // Завершенный статус
        return 'Завершён';                               // Русское обозначение для completed
      case ProjectStatus.archived:                       // Архивный статус
        return 'В архиве';                               // Русское обозначение для archived
    }                                                    // Завершение switch
  }                                                      // Завершение get displayName
}                                                        // Конец ProjectStatus
