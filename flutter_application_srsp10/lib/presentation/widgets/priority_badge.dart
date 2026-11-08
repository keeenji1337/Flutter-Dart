import 'package:flutter/material.dart';                  // Компоненты Flutter Material
import '../../core/theme/app_theme.dart';                // Цвета приложения
import '../../models/task_priority.dart';                // Перечисление приоритетов задач

// Визуальный бейдж приоритета задачи с цветовой кодировкой
class PriorityBadge extends StatelessWidget {            // Виджет бейджа приоритета
  final TaskPriority priority;                           // Отображаемый уровень приоритета

  const PriorityBadge({super.key, required this.priority}); // Конструктор

  // Определение цвета для каждого уровня приоритета
  Color _getColor() {                                    // Возврат цвета приоритета
    switch (priority) {                                  // Сопоставление константы
      case TaskPriority.low:                             // Низкий
        return AppTheme.priorityLowColor;                // Зеленый
      case TaskPriority.medium:                          // Средний
        return AppTheme.priorityMediumColor;             // Голубой
      case TaskPriority.high:                            // Высокий
        return AppTheme.priorityHighColor;               // Оранжевый
      case TaskPriority.critical:                        // Критический
        return AppTheme.priorityCriticalColor;           // Красный
    }                                                    // Завершение switch
  }                                                      // Завершение _getColor

  @override                                              // Построение интерфейса
  Widget build(BuildContext context) {                   // Метод build
    final color = _getColor();                           // Получаем цвет
    return Container(                                    // Контейнер с закруглением
      padding: const EdgeInsets.symmetric(               // Внутренние отступы
        horizontal: 8,                                   // Горизонтальный отступ
        vertical: 3,                                     // Вертикальный отступ
      ),                                                 // Завершение padding
      decoration: BoxDecoration(                         // Оформление фона
        color: color.withOpacity(0.12),                  // Полупрозрачный фон
        borderRadius: BorderRadius.circular(6),          // Скругление 6dp
        border: Border.all(color: color.withOpacity(0.3)), // Рамка
      ),                                                 // Завершение BoxDecoration
      child: Row(                                        // Строка с иконкой и текстом
        mainAxisSize: MainAxisSize.min,                  // Минимальный размер по контенту
        children: [                                      // Дочерние элементы
          Icon(Icons.flag_rounded, size: 12, color: color), // Иконка флажка приоритета
          const SizedBox(width: 4),                      // Промежуток 4dp
          Flexible(                                      // Защита от переполнения в узких ячейках
            child: Text(                                 // Текст приоритета
              priority.displayName,                      // Локализованное название
              maxLines: 1,                               // Строго одна строка
              overflow: TextOverflow.ellipsis,           // Обрезка троеточием при сжатии
              style: TextStyle(                          // Стиль текста
                color: color,                            // Цвет
                fontSize: 10.5,                          // Компактный размер шрифта
                fontWeight: FontWeight.w600,             // Полужирный
              ),                                         // Завершение TextStyle
            ),                                           // Завершение Text
          ),                                             // Завершение Flexible
        ],                                               // Завершение children
      ),                                                 // Завершение Row
    );                                                   // Завершение Container
  }                                                      // Завершение build
}                                                        // Конец класса PriorityBadge

