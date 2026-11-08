import 'package:flutter/material.dart';                  // Базовые компоненты Flutter Material
import 'package:flutter_bloc/flutter_bloc.dart';            // Управление состоянием BLoC
import '../../bloc/dashboard/dashboard_bloc.dart';        // BLoC панели статистики
import '../../bloc/dashboard/dashboard_event.dart';       // События дашборда
import '../../bloc/dashboard/dashboard_state.dart';       // Состояния дашборда
import '../widgets/priority_badge.dart';                 // Бейдж приоритета

// Экран аналитики и сводных показателей дашборда TaskFlow (п. 2.7)
class DashboardScreen extends StatefulWidget {           // Экран панели статистики
  const DashboardScreen({super.key});                    // Конструктор

  @override                                              // Создание состояния
  State<DashboardScreen> createState() => _DashboardScreenState(); // Привязка State
}                                                        // Конец DashboardScreen

class _DashboardScreenState extends State<DashboardScreen> { // Состояние дашборда
  @override                                              // Инициализация
  void initState() {                                     // initState
    super.initState();                                   // Базовый вызов
    context.read<DashboardBloc>().add(const LoadDashboardEvent()); // Запуск расчета SQL-метрик в SQLite
  }                                                      // Завершение initState

  // Построитель сводной карточки метрики
  Widget _buildMetricCard({                              // Вспомогательный метод построения плашки метрики
    required String title,                               // Заголовок карточки
    required String value,                               // Числовое значение
    required IconData icon,                              // Иконка показателя
    required Color color,                                // Акцентный цвет
  }) {                                                   // Тело построителя
    return Card(                                         // Карточка Material 3
      elevation: 2,                                      // Тень
      child: Padding(                                    // Внутренние отступы
        padding: const EdgeInsets.all(12),               // Компактный отступ 12dp
        child: Column(                                   // Вертикальная колонка
          crossAxisAlignment: CrossAxisAlignment.start,  // Выравнивание влево
          children: [                                    // Элементы карточки
            Row(                                         // Верхняя строка с иконкой
              mainAxisAlignment: MainAxisAlignment.spaceBetween, // По краям
              crossAxisAlignment: CrossAxisAlignment.center, // Центрирование по вертикали
              children: [                                // Дети строки
                Expanded(                                // Защита заголовка от горизонтального overflow
                  child: Text(                           // Заголовок карточки
                    title,                               // Название метрики
                    maxLines: 2,                         // До 2 строк
                    overflow: TextOverflow.ellipsis,     // Троеточие при сжатии
                    style: TextStyle(                    // Стиль текста
                      fontSize: 12,                      // Размер 12dp
                      color: Colors.grey.shade600,       // Цвет текста
                      fontWeight: FontWeight.w500,       // Начертание
                    ),                                   // Завершение TextStyle
                  ),                                     // Завершение Text
                ),                                       // Завершение Expanded
                const SizedBox(width: 4),                // Отступ 4dp
                CircleAvatar(                            // Круглая плашка иконки
                  radius: 14,                            // Радиус 14dp
                  backgroundColor: color.withOpacity(0.12), // Фон
                  child: Icon(icon, color: color, size: 16), // Иконка
                ),                                       // Завершение CircleAvatar
              ],                                         // Завершение children
            ),                                           // Завершение Row
            const Spacer(),                              // Заполняем вертикальное пространство
            Text(                                        // Значение метрики
              value,                                     // Число
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color), // Большой жирный шрифт
            ),                                           // Завершение Text
          ],                                             // Завершение children Column
        ),                                               // Завершение Column
      ),                                                 // Завершение Padding
    );                                                   // Завершение Card
  }                                                      // Конец _buildMetricCard

  @override                                              // Построение экрана дашборда
  Widget build(BuildContext context) {                   // Метод build
    return Scaffold(                                     // Основной контейнер экрана
      appBar: AppBar(                                    // Верхняя панель
        title: const Text('Панель статистики'),          // Заголовок
        actions: [                                       // Кнопки
          IconButton(                                    // Кнопка ручного пересчета SQL-запросов
            icon: const Icon(Icons.refresh),             // Иконка обновления
            tooltip: 'Обновить метрики из SQLite',       // Подсказка
            onPressed: () => context.read<DashboardBloc>().add(const RefreshDashboardEvent()), // В BLoC
          ),                                             // Завершение IconButton
        ],                                               // Завершение actions
      ),                                                 // Завершение AppBar
      body: BlocBuilder<DashboardBloc, DashboardState>(  // Слушатель и строитель дашборда
        builder: (context, state) {                      // Построитель UI
          if (state.isLoading && state.stats.totalProjects == 0 && state.stats.totalTasks == 0) { // Загрузка
            return const Center(child: CircularProgressIndicator()); // Спиннер
          }                                              // Конец if

          final s = state.stats;                         // Вычисленная статистика напрямую из SQLite

          return RefreshIndicator(                       // Свайп для обновления
            onRefresh: () async {                        // Обработка свайпа
              context.read<DashboardBloc>().add(const RefreshDashboardEvent()); // Пересчет
            },                                           // Завершение onRefresh
            child: ListView(                             // Список с прокруткой
              padding: const EdgeInsets.all(12),         // Внешние отступы 12dp
              children: [                                // Секции дашборда
                // 1. Сетка основных счетчиков: Проекты, Задачи, Завершенные, В работе, Просроченные (п. 2.7)
                GridView.count(                          // Адаптивная сетка карточек
                  shrinkWrap: true,                      // По размеру контента
                  physics: const NeverScrollableScrollPhysics(), // Отключение внутренней прокрутки
                  crossAxisCount: 2,                     // 2 колонки
                  childAspectRatio: 1.4,                 // Сбалансированные пропорции карточек
                  crossAxisSpacing: 8,                   // Горизонтальный шаг
                  mainAxisSpacing: 8,                    // Вертикальный шаг
                  children: [                            // 5 карточек аналитики
                    _buildMetricCard(title: 'Всего проектов', value: '${s.totalProjects}', icon: Icons.folder, color: Colors.indigo), // Проекты
                    _buildMetricCard(title: 'Всего задач', value: '${s.totalTasks}', icon: Icons.assignment, color: Colors.blue), // Задачи
                    _buildMetricCard(title: 'Завершено задач', value: '${s.completedTasks}', icon: Icons.check_circle, color: Colors.green), // Выполнено
                    _buildMetricCard(title: 'Незавершённых', value: '${s.incompleteTasks}', icon: Icons.pending_actions, color: Colors.orange), // В работе
                  ],                                     // Завершение children
                ),                                       // Завершение GridView.count
                const SizedBox(height: 8),               // Отступ
                // Отдельная широкая карточка для просроченных задач
                Card(                                    // Карточка просроченных задач
                  color: s.overdueTasks > 0 ? Colors.red.shade50 : Colors.white, // Розовый фон при наличии просрочки
                  child: ListTile(                       // ListTile
                    leading: Icon(Icons.warning_amber_rounded, color: s.overdueTasks > 0 ? Colors.red : Colors.grey, size: 32), // Иконка предупреждения
                    title: const Text('Просроченные задачи', style: TextStyle(fontWeight: FontWeight.bold)), // Заголовок
                    subtitle: const Text('Дедлайн истёк, а задача еще не завершена'), // Описание
                    trailing: Text(                      // Количество просроченных
                      '${s.overdueTasks}',               // Число
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: s.overdueTasks > 0 ? Colors.red : Colors.grey), // Стиль
                    ),                                   // Завершение Text
                  ),                                     // Завершение ListTile
                ),                                       // Завершение Card

                const SizedBox(height: 16),              // Отступ 16dp

                // 2. Распределение задач по уровням приоритета (GROUP BY priority в SQLite)
                const Text('Задачи по приоритетам', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), // Заголовок секции
                const SizedBox(height: 8),               // Отступ
                Card(                                    // Карточка приоритетов
                  child: Padding(                        // Отступы
                    padding: const EdgeInsets.all(12),   // 12dp
                    child: Column(                       // Колонка распределения
                      children: s.tasksByPriority.entries.map((entry) { // Итерация по приоритетам
                        final count = entry.value;       // Количество задач с этим приоритетом
                        final total = s.totalTasks == 0 ? 1 : s.totalTasks; // Защита от деления на ноль
                        final progress = count / total;  // Доля от общего числа
                        return Padding(                  // Отступ строки
                          padding: const EdgeInsets.symmetric(vertical: 4), // Отступ 4dp
                          child: Row(                    // Строка приоритета
                            children: [                  // Элементы
                              SizedBox(width: 116, child: PriorityBadge(priority: entry.key)), // Бейдж приоритета с запасом ширины
                              const SizedBox(width: 8),  // Отступ
                              Expanded(                  // Прогресс-бар доли приоритета
                                child: LinearProgressIndicator(value: progress, minHeight: 8, borderRadius: BorderRadius.circular(4)), // Полоса
                              ),                         // Завершение Expanded
                              const SizedBox(width: 12), // Отступ
                              Text('$count', style: const TextStyle(fontWeight: FontWeight.bold)), // Точное количество
                            ],                           // Завершение children
                          ),                             // Завершение Row
                        );                               // Завершение Padding
                      }).toList(),                       // Завершение map
                    ),                                   // Завершение Column
                  ),                                     // Завершение Padding
                ),                                       // Завершение Card

                const SizedBox(height: 16),              // Отступ 16dp

                // 3. Процент выполнения каждого проекта (расчет в SQLite, п. 2.7)
                const Text('Процент выполнения проектов', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), // Заголовок
                const SizedBox(height: 8),               // Отступ
                if (s.projectProgressList.isEmpty)       // Если проектов нет
                  const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Нет проектов для аналитики'))) // Пусто
                else                                     // Иначе строим список проектов
                  ...s.projectProgressList.map((prog) {  // Итерация по прогрессу проектов
                    return Card(                         // Карточка проекта
                      child: Padding(                    // Отступы
                        padding: const EdgeInsets.all(12), // Отступ 12dp
                        child: Column(                   // Колонка метрик проекта
                          crossAxisAlignment: CrossAxisAlignment.start, // Влево
                          children: [                    // Элементы
                            Row(                         // Верхняя строка с процентом
                              mainAxisAlignment: MainAxisAlignment.spaceBetween, // По краям
                              children: [                // Дети
                                Expanded(child: Text(prog.projectName, style: const TextStyle(fontWeight: FontWeight.bold))), // Имя
                                Text('${prog.completionPercentage.toStringAsFixed(1)}%', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)), // Процент
                              ],                         // Завершение children
                            ),                           // Завершение Row
                            const SizedBox(height: 6),   // Отступ
                            LinearProgressIndicator(     // Полоса выполнения
                              value: prog.completionPercentage / 100.0, // Доля от 0.0 до 1.0
                              minHeight: 8,              // Высота
                              borderRadius: BorderRadius.circular(4), // Скругление
                              color: prog.completionPercentage == 100.0 ? Colors.green : Colors.blue, // Зеленый при 100%
                            ),                           // Завершение LinearProgressIndicator
                            const SizedBox(height: 6),   // Отступ
                            Text('Выполнено: ${prog.completedTasks} из ${prog.totalTasks} задач', style: const TextStyle(fontSize: 12, color: Colors.grey)), // Числа
                          ],                             // Завершение children
                        ),                               // Завершение Column
                      ),                                 // Завершение Padding
                    );                                   // Завершение Card
                  }),                                    // Завершение map

                const SizedBox(height: 16),              // Отступ 16dp

                // 4. Количество задач у каждого исполнителя (LEFT JOIN и GROUP BY в SQLite, п. 2.7)
                const Text('Задачи по исполнителям', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), // Заголовок
                const SizedBox(height: 8),               // Отступ
                if (s.tasksByAssignee.isEmpty)           // Если нет данных
                  const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Нет данных по исполнителям'))) // Пусто
                else                                     // Иначе строим список
                  Card(                                  // Карточка списка исполнителей
                    child: ListView.separated(           // Разделенный список
                      shrinkWrap: true,                  // По размеру контента
                      physics: const NeverScrollableScrollPhysics(), // Без скролла
                      itemCount: s.tasksByAssignee.length, // Число исполнителей
                      separatorBuilder: (_, __) => const Divider(height: 1), // Разделитель
                      itemBuilder: (ctx, i) {            // Построитель строки
                        final a = s.tasksByAssignee[i];  // Метрика исполнителя
                        return ListTile(                 // ListTile
                          leading: const CircleAvatar(   // Аватар
                            radius: 14,                  // Радиус
                            child: Icon(Icons.person, size: 16), // Иконка
                          ),                             // Завершение CircleAvatar
                          title: Text(a.userName),       // Имя исполнителя
                          trailing: Container(           // Счетчик задач
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), // Отступы
                            decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), // Фон
                            child: Text('${a.taskCount} задач', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)), // Текст
                          ),                             // Завершение Container
                        );                               // Завершение ListTile
                      },                                 // Завершение itemBuilder
                    ),                                   // Завершение ListView.separated
                  ),                                     // Завершение Card
              ],                                         // Завершение children ListView
            ),                                           // Завершение ListView
          );                                             // Завершение RefreshIndicator
        },                                               // Завершение builder
      ),                                                 // Завершение BlocBuilder
    );                                                   // Завершение Scaffold
  }                                                      // Завершение build
}                                                        // Конец класса _DashboardScreenState

