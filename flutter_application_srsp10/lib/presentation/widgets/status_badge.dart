import 'package:flutter/material.dart';                  // Компоненты Flutter Material
import '../../core/theme/app_theme.dart';                // Константы цветов темы
import '../../models/task_status.dart';                  // Модель статуса задач

// Визуальный бейдж для отображения текущего статуса задачи с цветовой дифференциацией
class StatusBadge extends StatelessWidget {              // Неизменяемый виджет бейджа статуса
  final TaskStatus status;                               // Отображаемый статус задачи

  const StatusBadge({super.key, required this.status});  // Конструктор виджета

  // Определение цвета бейджа в зависимости от статуса
  Color _getColor() {                                    // Возвращает специфический цвет статуса
    switch (status) {                                    // Сопоставление статуса с цветовой константой
      case TaskStatus.todo:                              // Статус "Ожидает"
        return AppTheme.statusTodoColor;                 // Серо-голубой цвет
      case TaskStatus.inProgress:                        // Статус "В работе"
        return AppTheme.statusInProgressColor;           // Оранжевый цвет
      case TaskStatus.done:                              // Статус "Завершена"
        return AppTheme.statusDoneColor;                 // Зеленый цвет
      case TaskStatus.cancelled:                         // Статус "Отменена"
        return AppTheme.statusCancelledColor;            // Серый цвет
    }                                                    // Завершение switch
  }                                                      // Завершение _getColor

  @override                                              // Построение виджета
  Widget build(BuildContext context) {                   // Метод build
    final color = _getColor();                           // Получаем акцентный цвет
    return Container(                                    // Контейнер с фоном и рамкой
      padding: const EdgeInsets.symmetric(               // Внутренние отступы бейджа
        horizontal: 8,                                   // Горизонтальный отступ 8dp
        vertical: 4,                                     // Вертикальный отступ 4dp
      ),                                                 // Завершение EdgeInsets
      decoration: BoxDecoration(                         // Оформление контейнера
        color: color.withOpacity(0.12),                  // Полупрозрачный фон
        borderRadius: BorderRadius.circular(6),          // Скругление углов 6dp
        border: Border.all(color: color.withOpacity(0.4)), // Тонкая полупрозрачная рамка
      ),                                                 // Завершение BoxDecoration
      child: Text(                                       // Текстовый ярлык статуса
        status.displayName,                              // Локализованное название
        style: TextStyle(                                // Стиль текста
          color: color,                                  // Цвет текста совпадает с акцентом
          fontSize: 12,                                  // Размер шрифта 12sp
          fontWeight: FontWeight.w600,                   // Полужирное начертание
        ),                                               // Завершение TextStyle
      ),                                                 // Завершение Text
    );                                                   // Завершение Container
  }                                                      // Завершение build
}                                                        // Конец класса StatusBadge

