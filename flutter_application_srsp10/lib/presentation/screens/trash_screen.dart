import 'package:flutter/material.dart';                  // Базовые UI-компоненты Flutter Material
import 'package:flutter_bloc/flutter_bloc.dart';            // Управление состоянием BLoC
import '../../bloc/trash/trash_bloc.dart';                // BLoC корзины задач
import '../../bloc/trash/trash_event.dart';               // События корзины
import '../../bloc/trash/trash_state.dart';               // Состояния корзины
import '../../core/utils/date_formatter.dart';           // Форматирование дат
import '../widgets/confirm_dialog.dart';                 // Диалог подтверждения
import '../widgets/priority_badge.dart';                 // Бейдж приоритета
import '../widgets/status_badge.dart';                   // Бейдж статуса

// Экран корзины удаленных задач: Soft Delete, восстановление и окончательное удаление (п. 5.1)
class TrashScreen extends StatefulWidget {                // Виджет корзины задач
  const TrashScreen({super.key});                        // Конструктор

  @override                                              // Создание состояния
  State<TrashScreen> createState() => _TrashScreenState(); // Привязка State
}                                                        // Конец TrashScreen

class _TrashScreenState extends State<TrashScreen> {     // Состояние экрана корзины
  @override                                              // Инициализация
  void initState() {                                     // initState
    super.initState();                                   // Базовый initState
    context.read<TrashBloc>().add(const LoadTrashTasksEvent()); // Реактивная загрузка задач из корзины
  }                                                      // Завершение initState

  @override                                              // Построение экрана
  Widget build(BuildContext context) {                   // Метод build
    return Scaffold(                                     // Основной экран
      appBar: AppBar(                                    // Верхняя панель
        title: const Text('Корзина (Soft Delete)'),      // Заголовок
      ),                                                 // Завершение AppBar
      body: BlocConsumer<TrashBloc, TrashState>(         // Слушатель и строитель корзины
        listener: (context, state) {                     // Обработчик уведомлений
          if (state.errorMessage != null) {              // Ошибка
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.errorMessage!), backgroundColor: Colors.red)); // Снекбар
          }                                              // Конец if
          if (state.successMessage != null) {            // Успех
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.successMessage!), backgroundColor: Colors.green)); // Снекбар
          }                                              // Конец if
        },                                               // Завершение listener
        builder: (context, state) {                      // Построитель списка
          if (state.isLoading && state.deletedTasks.isEmpty) { // Загрузка
            return const Center(child: CircularProgressIndicator()); // Спиннер
          }                                              // Конец if
          if (state.deletedTasks.isEmpty) {              // Корзина пуста
            return Center(                               // Центрирование
              child: Column(                             // Колонка
                mainAxisAlignment: MainAxisAlignment.center, // По центру
                children: [                              // Дочерние элементы
                  Icon(Icons.delete_outline, size: 64, color: Colors.grey.shade400), // Большая иконка корзины
                  const SizedBox(height: 12),            // Отступ
                  const Text('Корзина пуста', style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold)), // Текст
                  const SizedBox(height: 4),             // Отступ
                  const Text('Удалённые задачи будут отображаться здесь', style: TextStyle(color: Colors.grey)), // Пояснение
                ],                                       // Завершение children
              ),                                         // Завершение Column
            );                                           // Завершение Center
          }                                              // Конец if

          return ListView.builder(                       // Список удаленных задач
            padding: const EdgeInsets.symmetric(vertical: 8), // Отступы
            itemCount: state.deletedTasks.length,        // Количество удаленных задач
            itemBuilder: (ctx, index) {                  // Построитель карточки
              final item = state.deletedTasks[index];    // Задача
              final task = item.task;                    // Сущность
              return Card(                               // Карточка удаленной задачи
                color: Colors.grey.shade50,              // Приглушенный фон
                child: Padding(                          // Отступы
                  padding: const EdgeInsets.all(12),     // 12dp
                  child: Column(                         // Колонка сведений
                    crossAxisAlignment: CrossAxisAlignment.start, // Влево
                    children: [                          // Элементы
                      Row(                               // Верхняя строка
                        children: [                      // Элементы
                          Text(item.projectName, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey, fontSize: 12)), // Проект
                          const Spacer(),                // Распорка
                          Text('Удалено: ${DateFormatter.formatDateTime(task.deletedAt)}', style: const TextStyle(fontSize: 11, color: Colors.red)), // Дата удаления
                        ],                               // Завершение children
                      ),                                 // Завершение Row
                      const SizedBox(height: 6),         // Отступ
                      Text(task.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), // Имя задачи
                      if (task.description.isNotEmpty) ...[ // Описание
                        const SizedBox(height: 4),       // Отступ
                        Text(task.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade700)), // Текст
                      ],                                 // Завершение if
                      const SizedBox(height: 8),         // Отступ
                      Row(                               // Статус и приоритет
                        children: [                      // Дети
                          StatusBadge(status: task.status), // Статус
                          const SizedBox(width: 8),      // Отступ
                          PriorityBadge(priority: task.priority), // Приоритет
                        ],                               // Завершение children
                      ),                                 // Завершение Row
                      const Divider(height: 16),         // Разделитель
                      Row(                               // Кнопки управления удаленной задачей
                        mainAxisAlignment: MainAxisAlignment.end, // Вправо
                        children: [                      // Кнопки
                          // Кнопка восстановления задачи из корзины (сброс deletedAt = null)
                          TextButton.icon(               // Восстановить
                            icon: const Icon(Icons.restore, color: Colors.green), // Иконка
                            label: const Text('Восстановить', style: TextStyle(color: Colors.green)), // Текст
                            onPressed: () {              // Нажатие
                              context.read<TrashBloc>().add(RestoreTrashTaskEvent(task.id)); // В BLoC
                            },                           // Завершение onPressed
                          ),                             // Завершение TextButton.icon
                          const SizedBox(width: 8),      // Отступ
                          // Кнопка окончательного удаления из базы данных SQLite
                          TextButton.icon(               // Удалить навсегда
                            icon: const Icon(Icons.delete_forever, color: Colors.red), // Иконка
                            label: const Text('Удалить навсегда', style: TextStyle(color: Colors.red)), // Текст
                            onPressed: () async {        // Нажатие
                              final confirm = await ConfirmDialog.show( // Диалог подтверждения
                                context,                 // Контекст
                                title: 'Удалить окончательно?', // Заголовок
                                message: 'Задача "${task.name}" и вся её история будут безвозвратно удалены из SQLite.', // Предупреждение
                                confirmLabel: 'Удалить навсегда', // Текст
                              );                         // Завершение show
                              if (confirm && context.mounted) { // Подтверждено
                                context.read<TrashBloc>().add(HardDeleteTrashTaskEvent(task.id)); // В BLoC
                              }                          // Конец if
                            },                           // Завершение onPressed
                          ),                             // Завершение TextButton.icon
                        ],                               // Завершение children
                      ),                                 // Завершение Row
                    ],                                   // Завершение children Column
                  ),                                     // Завершение Column
                ),                                       // Завершение Padding
              );                                         // Завершение Card
            },                                           // Завершение itemBuilder
          );                                             // Завершение ListView.builder
        },                                               // Завершение builder
      ),                                                 // Завершение BlocConsumer
    );                                                   // Завершение Scaffold
  }                                                      // Завершение build
}                                                        // Конец класса _TrashScreenState

