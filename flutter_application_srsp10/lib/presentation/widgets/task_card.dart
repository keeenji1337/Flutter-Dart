import 'package:flutter/material.dart';                  // Компоненты Flutter Material
import '../../core/utils/date_formatter.dart';           // Утилита форматирования дедлайна
import '../../models/task_status.dart';                  // Перечисление статусов
import '../../models/task_with_details.dart';            // Обогащенная модель задачи
import 'priority_badge.dart';                            // Бейдж приоритета
import 'status_badge.dart';                              // Бейдж статуса

// Виджет карточки задачи для списка и каталога с быстрыми действиями
class TaskCard extends StatelessWidget {                 // Неизменяемая карточка задачи
  final TaskWithDetails taskWithDetails;                 // Сущность задачи с проектом и исполнителем
  final VoidCallback onTap;                              // Коллбэк открытия экрана детального просмотра
  final ValueChanged<TaskStatus>? onStatusChanged;       // Коллбэк быстрой смены статуса
  final VoidCallback? onUndo;                            // Коллбэк отмены статуса (Undo)
  final VoidCallback? onDelete;                          // Коллбэк удаления в корзину

  const TaskCard({                                       // Конструктор карточки
    super.key,                                           // Ключ виджета
    required this.taskWithDetails,                       // Обязательная задача
    required this.onTap,                                 // Обязательный тап
    this.onStatusChanged,                                // Смена статуса
    this.onUndo,                                         // Отмена
    this.onDelete,                                       // Удаление
  });                                                    // Завершение конструктора

  @override                                              // Построение карточки
  Widget build(BuildContext context) {                   // Метод build
    final task = taskWithDetails.task;                   // Исходная запись задачи из SQLite
    final isOverdue = task.status.isIncomplete &&        // Проверка просрочен ли дедлайн
        task.deadline.isBefore(DateTime.now());          // Сравнение с текущим моментом

    return Card(                                         // Контейнер Card Material 3
      clipBehavior: Clip.antiAlias,                      // Обрезка по контуру
      child: InkWell(                                    // Обработка клика с эффектом Ripple
        onTap: onTap,                                    // Переход в детали
        child: Padding(                                  // Внутренние отступы карточки
          padding: const EdgeInsets.all(14),             // Отступ 14dp со всех сторон
          child: Column(                                 // Вертикальная колонка содержимого
            crossAxisAlignment: CrossAxisAlignment.start,// Выравнивание влево
            children: [                                  // Список дочерних виджетов
              Row(                                       // Верхняя строка с проектом и меню
                children: [                              // Дочерние элементы
                  Container(                             // Плашка с названием проекта
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), // Отступы
                    decoration: BoxDecoration(           // Оформление плашки
                      color: Colors.blueGrey.withOpacity(0.1), // Светло-серый фон
                      borderRadius: BorderRadius.circular(4), // Скругление 4dp
                    ),                                   // Завершение BoxDecoration
                    child: Text(                         // Название проекта
                      taskWithDetails.projectName,       // Имя проекта
                      style: const TextStyle(            // Стиль шрифта
                        fontSize: 11,                    // Размер 11sp
                        fontWeight: FontWeight.w600,     // Полужирный
                        color: Colors.blueGrey,          // Цвет текста
                      ),                                 // Завершение TextStyle
                    ),                                   // Завершение Text
                  ),                                     // Завершение Container
                  const Spacer(),                        // Заполнение пустого пространства
                  PopupMenuButton<String>(               // Меню дополнительных быстрых действий
                    icon: const Icon(Icons.more_vert, size: 20), // Иконка трех точек
                    onSelected: (val) {                  // Обработка выбора пункта
                      if (val == 'undo') onUndo?.call(); // Вызов отмены
                      if (val == 'delete') onDelete?.call(); // Вызов удаления
                    },                                   // Завершение onSelected
                    itemBuilder: (ctx) => [              // Построение элементов меню
                      const PopupMenuItem(               // Пункт Undo
                        value: 'undo',                   // Ключ
                        child: Row(                      // Строка с иконкой
                          children: [                    // Дети
                            Icon(Icons.undo, size: 18),  // Иконка возврата
                            SizedBox(width: 8),          // Отступ
                            Text('Отменить статус (Undo)'), // Текст
                          ],                             // Завершение children
                        ),                               // Завершение Row
                      ),                                 // Завершение PopupMenuItem
                      const PopupMenuItem(               // Пункт перемещения в корзину
                        value: 'delete',                 // Ключ
                        child: Row(                      // Строка
                          children: [                    // Дети
                            Icon(Icons.delete_outline, size: 18, color: Colors.red), // Иконка
                            SizedBox(width: 8),          // Отступ
                            Text('В корзину', style: TextStyle(color: Colors.red)), // Текст
                          ],                             // Завершение children
                        ),                               // Завершение Row
                      ),                                 // Завершение PopupMenuItem
                    ],                                   // Завершение itemBuilder
                  ),                                     // Завершение PopupMenuButton
                ],                                       // Завершение children строки
              ),                                         // Завершение Row
              const SizedBox(height: 6),                 // Разделитель 6dp
              Text(                                      // Название задачи
                task.name,                               // Имя задачи
                style: const TextStyle(                  // Стиль заголовка
                  fontSize: 16,                          // Размер 16sp
                  fontWeight: FontWeight.bold,           // Жирный
                ),                                       // Завершение TextStyle
                maxLines: 2,                             // Максимум 2 строки
                overflow: TextOverflow.ellipsis,         // Троеточие при переполнении
              ),                                         // Завершение Text
              if (task.description.isNotEmpty) ...[      // Если есть описание
                const SizedBox(height: 4),               // Разделитель 4dp
                Text(                                    // Описание задачи
                  task.description,                      // Текст описания
                  style: TextStyle(                      // Стиль описания
                    fontSize: 13,                        // Размер 13sp
                    color: Colors.grey.shade700,         // Приглушенный серый
                  ),                                     // Завершение TextStyle
                  maxLines: 2,                           // Максимум 2 строки
                  overflow: TextOverflow.ellipsis,       // Троеточие
                ),                                       // Завершение Text
              ],                                         // Завершение if
              const SizedBox(height: 12),                // Разделитель 12dp
              Wrap(                                      // Строка бейджей с переносом
                spacing: 8,                              // Расстояние между бейджами
                runSpacing: 4,                           // Расстояние между строками
                crossAxisAlignment: WrapCrossAlignment.center, // Центрирование
                children: [                              // Дочерние бейджи
                  StatusBadge(status: task.status),      // Бейдж статуса задачи
                  PriorityBadge(priority: task.priority),// Бейдж приоритета
                  Row(                                   // Срок с иконкой календаря
                    mainAxisSize: MainAxisSize.min,      // Минимальный размер
                    children: [                          // Дочерние элементы
                      Icon(                              // Иконка календаря
                        Icons.calendar_today_rounded,    // Иконка
                        size: 13,                        // Размер 13dp
                        color: isOverdue ? Colors.red : Colors.grey.shade600, // Красный если просрочен
                      ),                                 // Завершение Icon
                      const SizedBox(width: 4),          // Отступ
                      Text(                              // Дата дедлайна
                        DateFormatter.formatDate(task.deadline), // Форматированная дата
                        style: TextStyle(                // Стиль даты
                          fontSize: 12,                  // Размер 12sp
                          fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal, // Жирный если просрочен
                          color: isOverdue ? Colors.red : Colors.grey.shade700, // Цвет
                        ),                               // Завершение TextStyle
                      ),                                 // Завершение Text
                    ],                                   // Завершение children
                  ),                                     // Завершение Row
                ],                                       // Завершение children Wrap
              ),                                         // Завершение Wrap
              const SizedBox(height: 8),                 // Разделитель 8dp
              Row(                                       // Нижняя строка: исполнитель
                children: [                              // Дочерние элементы
                  Icon(Icons.person_outline, size: 16, color: Colors.grey.shade600), // Иконка человека
                  const SizedBox(width: 4),              // Отступ 4dp
                  Expanded(                              // Заполнение пространства
                    child: Text(                         // Имя исполнителя
                      taskWithDetails.assigneeName ?? 'Исполнитель не назначен', // Имя или заглушка
                      style: TextStyle(                  // Стиль имени
                        fontSize: 12,                    // Размер 12sp
                        fontStyle: taskWithDetails.assigneeName == null // Курсив если нет
                            ? FontStyle.italic           // Курсив
                            : FontStyle.normal,          // Обычный
                        color: Colors.grey.shade700,     // Цвет
                      ),                                 // Завершение TextStyle
                      overflow: TextOverflow.ellipsis,   // Троеточие
                    ),                                   // Завершение Text
                  ),                                     // Завершение Expanded
                  if (onStatusChanged != null)           // Если доступно быстрое изменение статуса
                    PopupMenuButton<TaskStatus>(         // Выпадающее меню смены статуса
                      tooltip: 'Сменить статус',         // Подсказка
                      onSelected: onStatusChanged,       // Вызов коллбэка с новым статусом
                      itemBuilder: (ctx) => TaskStatus.values.map((st) { // Элементы всех статусов
                        return PopupMenuItem(            // Пункт статуса
                          value: st,                     // Значение enum
                          child: Text(st.displayName),   // Текст статуса
                        );                               // Завершение PopupMenuItem
                      }).toList(),                       // Завершение map
                      child: Container(                  // Кнопка быстрой смены
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), // Отступы
                        decoration: BoxDecoration(       // Рамка
                          border: Border.all(color: Colors.grey.shade300), // Серая рамка
                          borderRadius: BorderRadius.circular(6), // Скругление
                        ),                               // Завершение BoxDecoration
                        child: const Row(                // Строка
                          mainAxisSize: MainAxisSize.min,// Минимальный размер
                          children: [                    // Дочерние элементы
                            Text('Статус', style: TextStyle(fontSize: 11)), // Текст кнопки
                            Icon(Icons.arrow_drop_down, size: 16), // Стрелка вниз
                          ],                             // Завершение children
                        ),                               // Завершение Row
                      ),                                 // Завершение child
                    ),                                   // Завершение PopupMenuButton
                ],                                       // Завершение children
              ),                                         // Завершение Row
            ],                                           // Завершение children Column
          ),                                             // Завершение Column
        ),                                               // Завершение Padding
      ),                                                 // Завершение InkWell
    );                                                   // Завершение Card
  }                                                      // Завершение build
}                                                        // Конец класса TaskCard

