import 'package:flutter/material.dart';                  // Базовые UI-компоненты Flutter Material
import 'package:flutter_bloc/flutter_bloc.dart';            // Управление состоянием BLoC
import '../../bloc/projects/projects_bloc.dart';          // BLoC проектов для выпадающего списка
import '../../bloc/tasks/tasks_bloc.dart';                // BLoC каталога задач
import '../../bloc/tasks/tasks_event.dart';               // События задач
import '../../bloc/tasks/tasks_state.dart';               // Состояния задач
import '../../core/utils/date_formatter.dart';           // Форматирование даты
import '../../models/task_filter.dart';                  // Модель фильтра
import '../../models/task_priority.dart';                // Перечисление приоритетов
import '../../models/task_status.dart';                  // Перечисление статусов
import '../../repositories/project_repository.dart';       // Репозиторий проектов для выборки участников
import '../widgets/confirm_dialog.dart';                 // Диалог подтверждения
import '../widgets/task_card.dart';                      // Виджет карточки задачи
import 'task_detail_screen.dart';                        // Экран детального просмотра задачи

// Экран каталога задач: поиск, фильтрация, сортировка, пагинация и создание задач
class TasksScreen extends StatefulWidget {               // Экран с локальным состоянием поиска
  const TasksScreen({super.key});                        // Конструктор

  @override                                              // Создание состояния
  State<TasksScreen> createState() => _TasksScreenState(); // Привязка State
}                                                        // Конец TasksScreen

class _TasksScreenState extends State<TasksScreen> {     // Класс состояния экрана задач
  final _searchController = TextEditingController();     // Контроллер текстового поля поиска

  @override                                              // Инициализация состояния
  void initState() {                                     // Вызывается при создании виджета
    super.initState();                                   // Базовый initState
    context.read<TasksBloc>().add(const LoadTasksEvent()); // Запуск реактивной загрузки задач
  }                                                      // Завершение initState

  @override                                              // Освобождение ресурсов
  void dispose() {                                       // Уничтожение контроллеров
    _searchController.dispose();                         // Удаление контроллера поиска
    super.dispose();                                     // Базовый dispose
  }                                                      // Завершение dispose

  // Диалог создания новой задачи (п. 2.3, 4.1)
  void _showCreateTaskDialog(BuildContext context) {     // Показывает форму создания задачи
    final nameCtrl = TextEditingController();            // Поле названия
    final descCtrl = TextEditingController();            // Поле описания
    final formKey = GlobalKey<FormState>();              // Ключ валидации формы

    final projects = context.read<ProjectsBloc>().state.projects; // Список доступных проектов
    if (projects.isEmpty) {                              // Если проектов нет в SQLite
      ScaffoldMessenger.of(context).showSnackBar(        // Показываем предупреждение
        const SnackBar(content: Text('Сначала создайте хотя бы один проект!')), // Текст
      );                                                 // Завершение showSnackBar
      return;                                            // Выходим
    }                                                    // Конец проверки проектов

    int selectedProjectId = projects.first.id;           // По умолчанию первый проект
    int? selectedAssigneeId;                             // Выбранный исполнитель (из участников проекта)
    TaskPriority selectedPriority = TaskPriority.medium; // Приоритет по умолчанию
    DateTime selectedDeadline = DateTime.now().add(const Duration(days: 3)); // Дедлайн через 3 дня

    final projectRepo = context.read<ProjectRepository>(); // Получаем репозиторий проектов

    showDialog(                                          // Открытие диалогового окна
      context: context,                                  // Контекст
      builder: (dialogCtx) => StatefulBuilder(           // Builder для локального обновления диалога
        builder: (ctx, setDialogState) {                 // Построитель содержимого
          return AlertDialog(                            // Модальный диалог
            title: const Text('Новая задача'),           // Заголовок диалога
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // Скругление
            content: SingleChildScrollView(              // Прокрутка при появлении клавиатуры
              child: Form(                               // Форма с валидацией
                key: formKey,                            // Ключ формы
                child: Column(                           // Колонка полей ввода
                  mainAxisSize: MainAxisSize.min,        // Минимальный размер
                  children: [                            // Поля формы
                    TextFormField(                       // Поле названия
                      controller: nameCtrl,              // Контроллер
                      decoration: const InputDecoration(labelText: 'Название задачи *'), // Метка
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Введите название' : null, // Валидатор
                    ),                                   // Завершение TextFormField
                    const SizedBox(height: 12),          // Отступ 12dp
                    TextFormField(                       // Поле описания
                      controller: descCtrl,              // Контроллер
                      decoration: const InputDecoration(labelText: 'Описание задачи'), // Метка
                      maxLines: 2,                       // 2 строки
                    ),                                   // Завершение TextFormField
                    const SizedBox(height: 12),          // Отступ
                    DropdownButtonFormField<int>(        // Выпадающий список проектов
                      value: selectedProjectId,          // Выбранный ID
                      decoration: const InputDecoration(labelText: 'Проект *'), // Метка
                      items: projects.map((p) => DropdownMenuItem( // Список проектов
                        value: p.id,                     // Значение ID
                        child: Text(p.name),             // Имя проекта
                      )).toList(),                       // Завершение map
                      onChanged: (val) {                 // Смена проекта
                        if (val != null) {               // Если выбран проект
                          setDialogState(() {            // Обновляем состояние диалога
                            selectedProjectId = val;     // Меняем ID проекта
                            selectedAssigneeId = null;   // Сбрасываем исполнителя (должен быть из нового проекта)
                          });                            // Завершение setDialogState
                        }                                // Конец if
                      },                                 // Завершение onChanged
                    ),                                   // Завершение DropdownButtonFormField
                    const SizedBox(height: 12),          // Отступ
                    FutureBuilder(                       // Загрузка участников выбранного проекта
                      future: projectRepo.getProjectMembers(selectedProjectId), // Запрос участников
                      builder: (context, snapshot) {     // Построитель
                        final members = snapshot.data ?? []; // Список участников
                        return DropdownButtonFormField<int?>( // Выпадающий список исполнителей
                          value: selectedAssigneeId,     // Выбранный исполнитель
                          decoration: const InputDecoration(labelText: 'Исполнитель (участник проекта)'), // Метка
                          items: [                       // Элементы списка
                            const DropdownMenuItem(value: null, child: Text('Не назначен')), // Пункт без исполнителя
                            ...members.map((m) => DropdownMenuItem( // Участники проекта
                              value: m.userId,           // ID пользователя
                              child: Text('${m.userName} (${m.role.displayName})'), // Имя и роль
                            )),                          // Завершение map
                          ],                             // Завершение items
                          onChanged: (val) => setDialogState(() => selectedAssigneeId = val), // Выбор исполнителя
                        );                               // Завершение DropdownButtonFormField
                      },                                 // Завершение builder
                    ),                                   // Завершение FutureBuilder
                    const SizedBox(height: 12),          // Отступ
                    DropdownButtonFormField<TaskPriority>( // Выбор приоритета
                      value: selectedPriority,           // Текущий приоритет
                      decoration: const InputDecoration(labelText: 'Приоритет'), // Метка
                      items: TaskPriority.values.map((pr) => DropdownMenuItem( // Приоритеты
                        value: pr,                       // Значение
                        child: Text(pr.displayName),     // Текст
                      )).toList(),                       // Завершение map
                      onChanged: (val) {                 // Смена приоритета
                        if (val != null) setDialogState(() => selectedPriority = val); // Обновление
                      },                                 // Завершение onChanged
                    ),                                   // Завершение DropdownButtonFormField
                    const SizedBox(height: 12),          // Отступ
                    ListTile(                            // Выбор даты дедлайна
                      contentPadding: EdgeInsets.zero,   // Без отступов
                      title: Text('Дедлайн: ${DateFormatter.formatDate(selectedDeadline)}'), // Дата
                      trailing: const Icon(Icons.calendar_month, color: Colors.blue), // Иконка календаря
                      onTap: () async {                  // Открытие дейтпикера
                        final picked = await showDatePicker( // Системный выбор даты
                          context: context,              // Контекст
                          initialDate: selectedDeadline, // Текущая дата
                          firstDate: DateTime(2020),     // Мин дата
                          lastDate: DateTime(2035),      // Макс дата
                        );                               // Завершение showDatePicker
                        if (picked != null) {            // Если дата выбрана
                          setDialogState(() => selectedDeadline = picked); // Обновляем дедлайн
                        }                                // Конец if
                      },                                 // Завершение onTap
                    ),                                   // Завершение ListTile
                  ],                                     // Завершение children
                ),                                       // Завершение Column
              ),                                         // Завершение Form
            ),                                           // Завершение SingleChildScrollView
            actions: [                                   // Кнопки диалога
              TextButton(                                // Отмена
                onPressed: () => Navigator.of(dialogCtx).pop(), // Закрытие диалога
                child: const Text('Отмена'),             // Текст
              ),                                         // Завершение TextButton
              ElevatedButton(                            // Создать
                onPressed: () {                          // Нажатие кнопки
                  if (formKey.currentState!.validate()) {// Проверка валидации
                    context.read<TasksBloc>().add(       // Отправка события в BLoC
                      CreateTaskEvent(                   // Создание задачи
                        name: nameCtrl.text,             // Имя
                        description: descCtrl.text,      // Описание
                        projectId: selectedProjectId,    // Проект
                        assigneeId: selectedAssigneeId,  // Исполнитель
                        priority: selectedPriority,      // Приоритет
                        deadline: selectedDeadline,      // Дедлайн
                      ),                                 // Завершение CreateTaskEvent
                    );                                   // Завершение add
                    Navigator.of(dialogCtx).pop();       // Закрытие диалога
                  }                                      // Конец if validate
                },                                       // Завершение onPressed
                child: const Text('Создать'),            // Текст кнопки
              ),                                         // Завершение ElevatedButton
            ],                                           // Завершение actions
          );                                             // Завершение AlertDialog
        },                                               // Завершение builder StatefulBuilder
      ),                                                 // Завершение StatefulBuilder
    );                                                   // Завершение showDialog
  }                                                      // Конец _showCreateTaskDialog

  @override                                              // Построение экрана
  Widget build(BuildContext context) {                   // Метод build
    return Scaffold(                                     // Основной контейнер экрана
      appBar: AppBar(                                    // Верхняя панель
        title: const Text('Задачи TaskFlow'),            // Заголовок
        actions: [                                       // Кнопки действий
          IconButton(                                    // Кнопка сброса фильтров
            tooltip: 'Сбросить фильтры',                 // Подсказка
            icon: const Icon(Icons.filter_alt_off),      // Иконка
            onPressed: () {                              // Сброс
              _searchController.clear();                 // Очистка поиска
              context.read<TasksBloc>().add(const FilterChangedEvent(TaskFilter())); // Дефолтный фильтр
            },                                           // Завершение onPressed
          ),                                             // Завершение IconButton
        ],                                               // Завершение actions
      ),                                                 // Завершение AppBar
      body: BlocConsumer<TasksBloc, TasksState>(         // Слушатель и строитель состояния задач
        listener: (context, state) {                     // Слушатель уведомлений и ошибок
          if (state.errorMessage != null) {              // Если возникла ошибка
            ScaffoldMessenger.of(context).showSnackBar(  // Показ снекбара ошибки
              SnackBar(content: Text(state.errorMessage!), backgroundColor: Colors.red), // Красный фон
            );                                           // Завершение showSnackBar
          }                                              // Конец if
          if (state.successMessage != null) {            // Если успешное действие
            ScaffoldMessenger.of(context).showSnackBar(  // Показ сообщения успеха
              SnackBar(content: Text(state.successMessage!), backgroundColor: Colors.green), // Зеленый
            );                                           // Завершение showSnackBar
          }                                              // Конец if
        },                                               // Завершение listener
        builder: (context, state) {                      // Построитель UI
          final currentFilter = state.filter;            // Текущий фильтр

          return Column(                                 // Главная вертикальная колонка
            children: [                                  // Элементы интерфейса
              // 1. Поисковая строка (LIKE %query% в SQLite)
              Padding(                                   // Отступы поисковой строки
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), // Отступы 16dp
                child: TextField(                        // Поле ввода поиска
                  controller: _searchController,         // Контроллер
                  decoration: InputDecoration(           // Оформление
                    hintText: 'Поиск по названию и описанию...', // Подсказка
                    prefixIcon: const Icon(Icons.search),// Иконка лупы
                    suffixIcon: _searchController.text.isNotEmpty // Кнопка очистки
                        ? IconButton(                    // Иконка крестика
                            icon: const Icon(Icons.clear), // Иконка
                            onPressed: () {              // Очистка
                              _searchController.clear(); // Сброс контроллера
                              context.read<TasksBloc>().add(const SearchQueryChangedEvent('')); // Сброс поиска
                            },                           // Завершение onPressed
                          )                              // Завершение IconButton
                        : null,                          // Без иконки если пусто
                  ),                                     // Завершение InputDecoration
                  onChanged: (query) {                   // При вводе символов
                    context.read<TasksBloc>().add(SearchQueryChangedEvent(query)); // Отправка в BLoC
                  },                                     // Завершение onChanged
                ),                                       // Завершение TextField
              ),                                         // Завершение Padding

              // 2. Горизонтальная панель фильтров по статусам и сортировке
              SingleChildScrollView(                     // Горизонтальный скролл чипов
                scrollDirection: Axis.horizontal,        // Горизонтальное направление
                padding: const EdgeInsets.symmetric(horizontal: 16), // Отступы по бокам
                child: Row(                              // Строка фильтрационных чипов
                  children: [                            // Чипы
                    // Фильтр по статусу
                    ...TaskStatus.values.map((st) {      // Чипы для каждого статуса
                      final isSelected = currentFilter.status == st; // Проверка выбора
                      return Padding(                    // Отступ чипа
                        padding: const EdgeInsets.only(right: 6), // Справа 6dp
                        child: FilterChip(               // Чип фильтра
                          label: Text(st.displayName),   // Имя статуса
                          selected: isSelected,          // Выбран ли
                          onSelected: (selected) {       // Клик по чипу
                            final newFilter = currentFilter.copyWith( // Новый фильтр
                              status: selected ? st : null, // Установка или сброс
                              clearStatus: !selected,    // Сброс
                            );                           // Завершение copyWith
                            context.read<TasksBloc>().add(FilterChangedEvent(newFilter)); // В BLoC
                          },                             // Завершение onSelected
                        ),                               // Завершение FilterChip
                      );                                 // Завершение Padding
                    }),                                  // Завершение map
                    const VerticalDivider(width: 16),    // Разделитель
                    // Сортировка по дате создания / дедлайну
                    ActionChip(                          // Чип смены поля сортировки
                      avatar: const Icon(Icons.sort, size: 16), // Иконка сортировки
                      label: Text(currentFilter.sortField == TaskSortField.deadline // Текст
                          ? 'Сортировка: Дедлайн'        // Дедлайн
                          : 'Сортировка: Дата создания'), // Дата создания
                      onPressed: () {                    // Переключение поля сортировки
                        final nextField = currentFilter.sortField == TaskSortField.deadline // Смена
                            ? TaskSortField.createdAt    // На дату создания
                            : TaskSortField.deadline;    // На дедлайн
                        context.read<TasksBloc>().add(   // В BLoC
                          FilterChangedEvent(currentFilter.copyWith(sortField: nextField)), // Обновление
                        );                               // Завершение add
                      },                                 // Завершение onPressed
                    ),                                   // Завершение ActionChip
                    const SizedBox(width: 6),            // Отступ 6dp
                    IconButton(                          // Кнопка направления сортировки ASC/DESC
                      icon: Icon(currentFilter.sortAscending // Иконка
                          ? Icons.arrow_upward           // Стрелка вверх
                          : Icons.arrow_downward),       // Стрелка вниз
                      tooltip: currentFilter.sortAscending ? 'По возрастанию' : 'По убыванию', // Подсказка
                      onPressed: () {                    // Переключение направления
                        context.read<TasksBloc>().add(   // В BLoC
                          FilterChangedEvent(currentFilter.copyWith( // Копия
                            sortAscending: !currentFilter.sortAscending, // Инверсия направления
                          )),                            // Завершение copyWith
                        );                               // Завершение add
                      },                                 // Завершение onPressed
                    ),                                   // Завершение IconButton
                  ],                                     // Завершение children Row
                ),                                       // Завершение Row
              ),                                         // Завершение SingleChildScrollView

              const Divider(height: 16),                 // Горизонтальный разделитель

              // 3. Список задач либо индикатор загрузки / пустой список
              Expanded(                                  // Занимает все свободное пространство экрана
                child: state.isLoading && state.tasks.isEmpty // Если идет начальная загрузка
                    ? const Center(child: CircularProgressIndicator()) // Спиннер
                    : state.tasks.isEmpty                // Если задач не найдено
                        ? const Center(child: Text('Задачи не найдены')) // Сообщение
                        : ListView.builder(              // Список карточек задач
                            itemCount: state.tasks.length, // Количество задач на текущей странице
                            itemBuilder: (ctx, index) {  // Построитель карточки
                              final taskWithDetails = state.tasks[index]; // Задача
                              return TaskCard(           // Карточка задачи
                                taskWithDetails: taskWithDetails, // Данные задачи
                                onTap: () {              // Открытие экрана детального просмотра
                                  Navigator.of(context).push( // Переход на экран задачи
                                    MaterialPageRoute(   // Маршрут
                                      builder: (_) => TaskDetailScreen(taskId: taskWithDetails.task.id), // Экран
                                    ),                   // Завершение MaterialPageRoute
                                  );                     // Завершение push
                                },                       // Завершение onTap
                                onStatusChanged: (newStatus) { // Быстрая смена статуса
                                  context.read<TasksBloc>().add( // В BLoC
                                    QuickChangeStatusEvent( // Событие смены
                                      taskId: taskWithDetails.task.id, // ID задачи
                                      newStatus: newStatus, // Новый статус
                                    ),                   // Завершение QuickChangeStatusEvent
                                  );                     // Завершение add
                                },                       // Завершение onStatusChanged
                                onUndo: () {             // Отмена последнего изменения статуса (Undo, п. 5.2)
                                  context.read<TasksBloc>().add( // В BLoC
                                    UndoLastStatusEvent(taskId: taskWithDetails.task.id), // Событие Undo
                                  );                     // Завершение add
                                },                       // Завершение onUndo
                                onDelete: () async {     // Перемещение в корзину (Soft Delete, п. 5.1)
                                  final confirm = await ConfirmDialog.show( // Диалог подтверждения
                                    context,             // Контекст
                                    title: 'Переместить в корзину?', // Заголовок
                                    message: 'Задачу можно будет восстановить из раздела "Корзина".', // Текст
                                    confirmLabel: 'В корзину', // Текст кнопки
                                    confirmColor: Colors.orange, // Оранжевый цвет
                                  );                     // Завершение show
                                  if (confirm && context.mounted) { // Если подтверждено
                                    context.read<TasksBloc>().add( // В BLoC
                                      SoftDeleteTaskEvent(taskWithDetails.task.id), // Событие soft-delete
                                    );                   // Завершение add
                                  }                      // Конец if
                                },                       // Завершение onDelete
                              );                         // Завершение TaskCard
                            },                           // Завершение itemBuilder
                          ),                             // Завершение ListView.builder
              ),                                         // Завершение Expanded

              // 4. Панель пагинации (п. 4.4)
              Container(                                 // Нижняя плашка пагинации
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), // Отступы
                decoration: BoxDecoration(               // Оформление
                  color: Colors.white,                   // Белый фон
                  boxShadow: [                           // Легкая тень снизу
                    BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, -1)), // Тень
                  ],                                     // Завершение тени
                ),                                       // Завершение BoxDecoration
                child: Row(                              // Строка элементов пагинации
                  mainAxisAlignment: MainAxisAlignment.spaceBetween, // Разнесение по краям
                  children: [                            // Дочерние элементы
                    TextButton.icon(                     // Кнопка назад
                      icon: const Icon(Icons.chevron_left), // Стрелка влево
                      label: const Text('Назад'),        // Текст
                      onPressed: state.filter.offset > 0 // Активна если не на первой странице
                          ? () => context.read<TasksBloc>().add(const PreviousPageEvent()) // В BLoC
                          : null,                        // Деактивирована
                    ),                                   // Завершение TextButton.icon
                    Text(                                // Индикатор текущей страницы
                      'Страница ${state.currentPage}',   // Номер страницы
                      style: const TextStyle(fontWeight: FontWeight.bold), // Полужирный шрифт
                    ),                                   // Завершение Text
                    TextButton.icon(                     // Кнопка вперед
                      icon: const Icon(Icons.chevron_right), // Стрелка вправо
                      label: const Text('Вперёд'),       // Текст
                      onPressed: state.tasks.length >= state.filter.limit // Активна если страница полная
                          ? () => context.read<TasksBloc>().add(const NextPageEvent()) // В BLoC
                          : null,                        // Деактивирована
                    ),                                   // Завершение TextButton.icon
                  ],                                     // Завершение children
                ),                                       // Завершение Row
              ),                                         // Завершение Container
            ],                                           // Завершение children главной Column
          );                                             // Завершение Column
        },                                               // Завершение builder BlocConsumer
      ),                                                 // Завершение BlocConsumer
      floatingActionButton: FloatingActionButton.extended( // Кнопка создания задачи (FAB)
        onPressed: () => _showCreateTaskDialog(context), // Открытие диалога создания
        icon: const Icon(Icons.add),                     // Иконка плюса
        label: const Text('Создать задачу'),             // Текст кнопки
      ),                                                 // Завершение FAB
    );                                                   // Завершение Scaffold
  }                                                      // Завершение build
}                                                        // Конец класса _TasksScreenState

