import 'package:flutter/material.dart';                  // Базовые компоненты Flutter Material
import 'package:flutter_bloc/flutter_bloc.dart';            // Управление состоянием с помощью BLoC
import '../../bloc/task_detail/task_detail_bloc.dart';    // BLoC детального экрана задачи
import '../../bloc/task_detail/task_detail_event.dart';   // События экрана задачи
import '../../bloc/task_detail/task_detail_state.dart';   // Состояния экрана задачи
import '../../bloc/users/users_bloc.dart';                // BLoC пользователей для выбора автора комментария
import '../../core/utils/date_formatter.dart';           // Утилита форматирования дат
import '../../models/task_priority.dart';                // Модель приоритета
import '../../models/task_status.dart';                  // Модель статуса
import '../../repositories/project_repository.dart';       // Репозиторий проектов
import '../../repositories/task_repository.dart';          // Репозиторий задач
import '../widgets/priority_badge.dart';                 // Бейдж приоритета
import '../widgets/status_badge.dart';                   // Бейдж статуса

// Экран детального просмотра задачи, истории изменений, комментариев и файлов-вложений
class TaskDetailScreen extends StatelessWidget {         // Экран задачи со встроенным провайдером BLoC
  final int taskId;                                      // Идентификатор просматриваемой задачи

  const TaskDetailScreen({super.key, required this.taskId}); // Конструктор экрана

  @override                                              // Построение виджета
  Widget build(BuildContext context) {                   // Метод build
    return BlocProvider(                                 // Локальный BLoC провайдер для экрана задачи
      create: (ctx) => TaskDetailBloc(                   // Создание TaskDetailBloc
        taskRepository: ctx.read<TaskRepository>(),      // Внедрение репозитория задач
        projectRepository: ctx.read<ProjectRepository>(), // Внедрение репозитория проектов
      )..add(LoadTaskDetailEvent(taskId)),               // Запуск начальной загрузки по ID
      child: const _TaskDetailView(),                    // Дочернее отображение
    );                                                   // Завершение BlocProvider
  }                                                      // Завершение build
}                                                        // Конец TaskDetailScreen

// Внутреннее представление экрана задачи со вкладками истории, комментариев и вложений
class _TaskDetailView extends StatefulWidget {            // Класс отображения со вкладками
  const _TaskDetailView();                               // Конструктор

  @override                                              // Создание State
  State<_TaskDetailView> createState() => _TaskDetailViewState(); // Привязка состояния
}                                                        // Конец _TaskDetailView

class _TaskDetailViewState extends State<_TaskDetailView> with SingleTickerProviderStateMixin { // С миксином анимации
  late TabController _tabController;                     // Контроллер вкладок

  @override                                              // Инициализация контроллера
  void initState() {                                     // initState
    super.initState();                                   // Базовый вызов
    _tabController = TabController(length: 3, vsync: this); // 3 вкладки: История, Комментарии, Вложения
  }                                                      // Завершение initState

  @override                                              // Освобождение ресурсов
  void dispose() {                                       // dispose
    _tabController.dispose();                            // Уничтожение TabController
    super.dispose();                                     // Базовый dispose
  }                                                      // Завершение dispose

  // Диалог редактирования параметров задачи
  void _showEditTaskDialog(BuildContext context, TaskDetailState state) { // Форма редактирования
    final task = state.task!.task;                       // Исходная задача
    final nameCtrl = TextEditingController(text: task.name); // Название
    final descCtrl = TextEditingController(text: task.description); // Описание
    TaskPriority priority = task.priority;               // Приоритет
    DateTime deadline = task.deadline;                   // Дедлайн

    showDialog(                                          // Открытие модального окна
      context: context,                                  // Контекст
      builder: (dlgCtx) => StatefulBuilder(              // Локальный builder диалога
        builder: (ctx, setDlgState) => AlertDialog(      // AlertDialog
          title: const Text('Редактировать задачу'),     // Заголовок
          content: SingleChildScrollView(                // Скролл
            child: Column(                               // Колонка полей
              mainAxisSize: MainAxisSize.min,            // Минимальный размер
              children: [                                // Поля
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Название')), // Имя
                const SizedBox(height: 12),              // Отступ
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Описание'), maxLines: 3), // Описание
                const SizedBox(height: 12),              // Отступ
                DropdownButtonFormField<TaskPriority>(   // Выбор приоритета
                  value: priority,                       // Значение
                  decoration: const InputDecoration(labelText: 'Приоритет'), // Метка
                  items: TaskPriority.values.map((p) => DropdownMenuItem(value: p, child: Text(p.displayName))).toList(), // Список
                  onChanged: (val) { if (val != null) setDlgState(() => priority = val); }, // Обновление
                ),                                       // Завершение Dropdown
                const SizedBox(height: 12),              // Отступ
                ListTile(                                // Выбор дедлайна
                  title: Text('Дедлайн: ${DateFormatter.formatDate(deadline)}'), // Текст
                  trailing: const Icon(Icons.calendar_today, color: Colors.blue), // Иконка
                  onTap: () async {                      // Дейтпикер
                    final picked = await showDatePicker(context: context, initialDate: deadline, firstDate: DateTime(2020), lastDate: DateTime(2035)); // Выбор
                    if (picked != null) setDlgState(() => deadline = picked); // Обновление
                  },                                     // Завершение onTap
                ),                                       // Завершение ListTile
              ],                                         // Завершение children
            ),                                           // Завершение Column
          ),                                             // Завершение SingleChildScrollView
          actions: [                                     // Кнопки
            TextButton(onPressed: () => Navigator.pop(dlgCtx), child: const Text('Отмена')), // Отмена
            ElevatedButton(                              // Сохранить
              onPressed: () {                            // Обработка клика
                context.read<TaskDetailBloc>().add(      // В BLoC
                  UpdateTaskInfoEvent(                   // Обновление задачи
                    taskId: task.id,                     // ID задачи
                    name: nameCtrl.text,                 // Имя
                    description: descCtrl.text,          // Описание
                    priority: priority,                  // Приоритет
                    deadline: deadline,                  // Дедлайн
                  ),                                     // Завершение UpdateTaskInfoEvent
                );                                       // Завершение add
                Navigator.pop(dlgCtx);                   // Закрытие диалога
              },                                         // Завершение onPressed
              child: const Text('Сохранить'),            // Текст кнопки
            ),                                           // Завершение ElevatedButton
          ],                                             // Завершение actions
        ),                                               // Завершение AlertDialog
      ),                                                 // Завершение StatefulBuilder
    );                                                   // Завершение showDialog
  }                                                      // Конец _showEditTaskDialog

  // Диалог переназначения исполнителя (только из участников проекта, п. 2.3, 4.1)
  void _showReassignDialog(BuildContext context, TaskDetailState state) { // Форма переназначения
    int? selectedAssignee = state.task!.task.assigneeId; // Текущий исполнитель
    showDialog(                                          // Открытие диалога
      context: context,                                  // Контекст
      builder: (dlgCtx) => StatefulBuilder(              // StatefulBuilder
        builder: (ctx, setDlgState) => AlertDialog(      // AlertDialog
          title: const Text('Назначить исполнителя'),    // Заголовок
          content: DropdownButtonFormField<int?>(        // Выпадающий список участников проекта
            value: selectedAssignee,                     // Выбранный ID
            decoration: const InputDecoration(labelText: 'Исполнитель (участник проекта)'), // Метка
            items: [                                     // Элементы
              const DropdownMenuItem(value: null, child: Text('Снять исполнителя')), // Сброс
              ...state.projectMembers.map((m) => DropdownMenuItem( // Участники проекта
                value: m.userId,                         // ID
                child: Text('${m.userName} (${m.role.displayName})'), // Имя и роль
              )),                                        // Завершение map
            ],                                           // Завершение items
            onChanged: (val) => setDlgState(() => selectedAssignee = val), // Смена
          ),                                             // Завершение Dropdown
          actions: [                                     // Кнопки
            TextButton(onPressed: () => Navigator.pop(dlgCtx), child: const Text('Отмена')), // Отмена
            ElevatedButton(                              // Подтвердить
              onPressed: () {                            // Клик
                context.read<TaskDetailBloc>().add(      // В BLoC
                  ReassignTaskEvent(                     // Атомарное переназначение
                    taskId: state.task!.task.id,         // ID задачи
                    newAssigneeId: selectedAssignee,     // Новый исполнитель
                  ),                                     // Завершение ReassignTaskEvent
                );                                       // Завершение add
                Navigator.pop(dlgCtx);                   // Закрытие диалога
              },                                         // Завершение onPressed
              child: const Text('Назначить'),            // Текст
            ),                                           // Завершение ElevatedButton
          ],                                             // Завершение actions
        ),                                               // Завершение AlertDialog
      ),                                                 // Завершение StatefulBuilder
    );                                                   // Завершение showDialog
  }                                                      // Конец _showReassignDialog

  // Диалог добавления комментария (п. 2.5)
  void _showAddCommentDialog(BuildContext context, int taskId) { // Форма добавления комментария
    final textCtrl = TextEditingController();            // Текст комментария
    final users = context.read<UsersBloc>().state.users; // Все пользователи
    if (users.isEmpty) {                                 // Если нет пользователей
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Сначала создайте хотя бы одного пользователя!'))); // Предупреждение
      return;                                            // Выход
    }                                                    // Конец if
    int selectedAuthorId = users.first.id;               // Первый автор по умолчанию

    showDialog(                                          // Диалог
      context: context,                                  // Контекст
      builder: (dlgCtx) => StatefulBuilder(              // Builder
        builder: (ctx, setDlgState) => AlertDialog(      // AlertDialog
          title: const Text('Новый комментарий'),        // Заголовок
          content: Column(                               // Колонка
            mainAxisSize: MainAxisSize.min,              // Размер
            children: [                                  // Поля
              DropdownButtonFormField<int>(              // Выбор автора
                value: selectedAuthorId,                 // Автор
                decoration: const InputDecoration(labelText: 'Автор комментария'), // Метка
                items: users.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name))).toList(), // Список
                onChanged: (val) { if (val != null) setDlgState(() => selectedAuthorId = val); }, // Обновление
              ),                                         // Завершение Dropdown
              const SizedBox(height: 12),                // Отступ
              TextField(                                 // Текст комментария
                controller: textCtrl,                    // Контроллер
                decoration: const InputDecoration(labelText: 'Текст комментария'), // Метка
                maxLines: 3,                             // 3 строки
              ),                                         // Завершение TextField
            ],                                           // Завершение children
          ),                                             // Завершение Column
          actions: [                                     // Кнопки
            TextButton(onPressed: () => Navigator.pop(dlgCtx), child: const Text('Отмена')), // Отмена
            ElevatedButton(                              // Добавить
              onPressed: () {                            // Нажатие
                if (textCtrl.text.trim().isNotEmpty) {   // Если не пусто
                  context.read<TaskDetailBloc>().add(    // В BLoC
                    AddCommentEvent(taskId: taskId, authorId: selectedAuthorId, text: textCtrl.text), // Событие
                  );                                     // Завершение add
                  Navigator.pop(dlgCtx);                 // Закрытие
                }                                        // Конец if
              },                                         // Завершение onPressed
              child: const Text('Отправить'),            // Текст кнопки
            ),                                           // Завершение ElevatedButton
          ],                                             // Завершение actions
        ),                                               // Завершение AlertDialog
      ),                                                 // Завершение StatefulBuilder
    );                                                   // Завершение showDialog
  }                                                      // Конец _showAddCommentDialog

  // Диалог прикрепления файла-вложения (п. 2.6)
  void _showAddAttachmentDialog(BuildContext context, int taskId) { // Форма прикрепления вложения
    final fileNameCtrl = TextEditingController(text: 'Техническое_задание.pdf'); // Пример имени файла
    final filePathCtrl = TextEditingController(text: '/data/user/0/com.taskflow/files/tz.pdf'); // Пример пути к файлу

    showDialog(                                          // Диалог
      context: context,                                  // Контекст
      builder: (dlgCtx) => AlertDialog(                  // AlertDialog
        title: const Text('Прикрепить файл'),            // Заголовок
        content: Column(                                 // Колонка
          mainAxisSize: MainAxisSize.min,                // Размер
          children: [                                    // Поля
            TextField(controller: fileNameCtrl, decoration: const InputDecoration(labelText: 'Имя файла')), // Имя
            const SizedBox(height: 12),                  // Отступ
            TextField(controller: filePathCtrl, decoration: const InputDecoration(labelText: 'Локальный путь к файлу')), // Путь
          ],                                             // Завершение children
        ),                                               // Завершение Column
        actions: [                                       // Кнопки
          TextButton(onPressed: () => Navigator.pop(dlgCtx), child: const Text('Отмена')), // Отмена
          ElevatedButton(                                // Прикрепить
            onPressed: () {                              // Нажатие
              if (fileNameCtrl.text.isNotEmpty && filePathCtrl.text.isNotEmpty) { // Валидация
                context.read<TaskDetailBloc>().add(      // В BLoC
                  AddAttachmentEvent(taskId: taskId, fileName: fileNameCtrl.text, filePath: filePathCtrl.text), // Событие
                );                                       // Завершение add
                Navigator.pop(dlgCtx);                   // Закрытие
              }                                          // Конец if
            },                                           // Завершение onPressed
            child: const Text('Прикрепить'),             // Текст
          ),                                             // Завершение ElevatedButton
        ],                                               // Завершение actions
      ),                                                 // Завершение AlertDialog
    );                                                   // Завершение showDialog
  }                                                      // Конец _showAddAttachmentDialog

  @override                                              // Построение интерфейса экрана
  Widget build(BuildContext context) {                   // Метод build
    return BlocConsumer<TaskDetailBloc, TaskDetailState>(// Слушатель состояний задачи
      listener: (context, state) {                       // Обработчик уведомлений
        if (state.errorMessage != null) {                // Ошибка
          ScaffoldMessenger.of(context).showSnackBar(    // Снекбар ошибки
            SnackBar(content: Text(state.errorMessage!), backgroundColor: Colors.red), // Красный
          );                                             // Завершение showSnackBar
        }                                                // Конец if
        if (state.successMessage != null) {              // Успех
          ScaffoldMessenger.of(context).showSnackBar(    // Снекбар успеха
            SnackBar(content: Text(state.successMessage!), backgroundColor: Colors.green), // Зеленый
          );                                             // Завершение showSnackBar
        }                                                // Конец if
      },                                                 // Завершение listener
      builder: (context, state) {                        // Построитель UI
        if (state.isLoading && state.task == null) {     // Загрузка
          return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator())); // Спиннер
        }                                                // Конец if
        if (state.task == null) {                        // Не найдена
          return Scaffold(appBar: AppBar(), body: const Center(child: Text('Задача не найдена'))); // Ошибка
        }                                                // Конец if

        final task = state.task!.task;                   // Исходная задача

        return Scaffold(                                 // Корневой Scaffold
          appBar: AppBar(                                // Верхняя панель
            title: Text(task.name, overflow: TextOverflow.ellipsis), // Название задачи
            actions: [                                   // Кнопки действий
              IconButton(                                // Кнопка отмены последнего статуса (Undo, п. 5.2)
                icon: const Icon(Icons.undo),            // Иконка возврата
                tooltip: 'Отменить последнее изменение статуса (Undo)', // Подсказка
                onPressed: () {                          // Отмена
                  context.read<TaskDetailBloc>().add(    // В BLoC
                    UndoDetailStatusEvent(taskId: task.id), // Событие отката
                  );                                     // Завершение add
                },                                       // Завершение onPressed
              ),                                         // Завершение IconButton
              IconButton(                                // Кнопка редактирования
                icon: const Icon(Icons.edit_outlined),   // Иконка карандаша
                tooltip: 'Редактировать задачу',         // Подсказка
                onPressed: () => _showEditTaskDialog(context, state), // Открытие формы
              ),                                         // Завершение IconButton
            ],                                           // Завершение actions
          ),                                             // Завершение AppBar
          body: Column(                                  // Главная колонка
            children: [                                  // Элементы
              // Верхний информационный блок карточки задачи
              Card(                                      // Карточка деталей
                margin: const EdgeInsets.all(12),        // Отступы 12dp
                child: Padding(                          // Внутренние отступы
                  padding: const EdgeInsets.all(16),     // Отступ 16dp
                  child: Column(                         // Колонка сведений
                    crossAxisAlignment: CrossAxisAlignment.start, // Влево
                    children: [                          // Сведения
                      Row(                               // Первая строка: Проект и Статус
                        mainAxisAlignment: MainAxisAlignment.spaceBetween, // По краям
                        children: [                      // Элементы
                          Text('Проект: ${state.task!.projectName}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)), // Проект
                          StatusBadge(status: task.status), // Бейдж статуса
                        ],                               // Завершение children
                      ),                                 // Завершение Row
                      const SizedBox(height: 8),         // Отступ 8dp
                      Text(task.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), // Имя задачи
                      if (task.description.isNotEmpty) ...[ // Описание
                        const SizedBox(height: 6),       // Отступ 6dp
                        Text(task.description, style: TextStyle(color: Colors.grey.shade700)), // Текст описания
                      ],                                 // Завершение if
                      const Divider(height: 20),         // Разделитель
                      Row(                               // Строка приоритета и дедлайна
                        mainAxisAlignment: MainAxisAlignment.spaceBetween, // По краям
                        children: [                      // Элементы
                          PriorityBadge(priority: task.priority), // Бейдж приоритета
                          Text('Срок: ${DateFormatter.formatDate(task.deadline)}', style: const TextStyle(fontWeight: FontWeight.w600)), // Дедлайн
                        ],                               // Завершение children
                      ),                                 // Завершение Row
                      const SizedBox(height: 12),        // Отступ
                      // Карточка исполнителя с кнопкой переназначения (п. 2.3, 4.1)
                      InkWell(                           // Кликабельная область исполнителя
                        onTap: () => _showReassignDialog(context, state), // Вызов переназначения
                        child: Container(                // Контейнер исполнителя
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), // Отступы
                          decoration: BoxDecoration(     // Оформление
                            color: Colors.blue.withOpacity(0.06), // Светло-голубой фон
                            borderRadius: BorderRadius.circular(8), // Скругление
                            border: Border.all(color: Colors.blue.withOpacity(0.2)), // Рамка
                          ),                               // Завершение BoxDecoration
                          child: Row(                    // Строка исполнителя
                            children: [                  // Элементы
                              const Icon(Icons.person, color: Colors.blue, size: 20), // Иконка
                              const SizedBox(width: 8),  // Отступ
                              Expanded(                  // Имя
                                child: Text(             // Текст исполнителя
                                  state.task!.assigneeName != null // Проверка
                                      ? 'Исполнитель: ${state.task!.assigneeName}' // Имя
                                      : 'Исполнитель не назначен (нажмите для выбора)', // Заглушка
                                  style: TextStyle(      // Стиль
                                    fontWeight: FontWeight.w500, // Полужирный
                                    color: state.task!.assigneeName != null ? Colors.black87 : Colors.blue, // Цвет
                                  ),                     // Завершение TextStyle
                                ),                       // Завершение Text
                              ),                         // Завершение Expanded
                              const Icon(Icons.edit, size: 16, color: Colors.blue), // Иконка смены
                            ],                           // Завершение children
                          ),                             // Завершение Row
                        ),                               // Завершение Container
                      ),                                 // Завершение InkWell
                      const SizedBox(height: 10),        // Отступ
                      // Быстрая смена статуса из детального экрана (п. 2.3, 2.4)
                      Row(                               // Строка кнопок статусов
                        children: [                      // Элементы
                          const Text('Сменить статус:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)), // Метка
                          const SizedBox(width: 8),      // Отступ
                          Expanded(                      // Выпадающий список статусов
                            child: DropdownButton<TaskStatus>( // Dropdown
                              isExpanded: true,          // На всю ширину
                              value: task.status,        // Текущий статус
                              items: TaskStatus.values.map((st) => DropdownMenuItem( // Все статусы
                                value: st,               // Значение
                                child: Text(st.displayName), // Имя
                              )).toList(),               // Завершение map
                              onChanged: (newSt) {       // Смена статуса
                                if (newSt != null && newSt != task.status) { // Если изменился
                                  context.read<TaskDetailBloc>().add( // В BLoC
                                    ChangeTaskStatusEvent(taskId: task.id, newStatus: newSt), // Событие смены
                                  );                     // Завершение add
                                }                        // Конец if
                              },                         // Завершение onChanged
                            ),                           // Завершение DropdownButton
                          ),                             // Завершение Expanded
                        ],                               // Завершение children
                      ),                                 // Завершение Row
                    ],                                   // Завершение children Column
                  ),                                     // Завершение Column
                ),                                       // Завершение Padding
              ),                                         // Завершение Card

              // Вкладки: 1. История изменений (п. 2.4), 2. Комментарии (п. 2.5), 3. Вложения (п. 2.6)
              TabBar(                                    // Панель табов
                controller: _tabController,              // Контроллер
                labelColor: Colors.blue,                 // Активный синий
                tabs: [                                  // Вкладки
                  Tab(icon: const Icon(Icons.history), text: 'История (${state.history.length})'), // Таб истории
                  Tab(icon: const Icon(Icons.comment), text: 'Комменты (${state.comments.length})'), // Таб комментариев
                  Tab(icon: const Icon(Icons.attach_file), text: 'Файлы (${state.attachments.length})'), // Таб файлов
                ],                                       // Завершение tabs
              ),                                         // Завершение TabBar

              // Содержимое вкладок
              Expanded(                                  // Заполнение оставшегося места экрана
                child: TabBarView(                       // Вьювер вкладок
                  controller: _tabController,            // Контроллер
                  children: [                            // 3 экрана вкладок
                    // Вкладка 1: Полный аудит и история изменений задачи (п. 2.4)
                    state.history.isEmpty                // Проверка истории
                        ? const Center(child: Text('История изменений пуста')) // Пусто
                        : ListView.separated(            // Список истории
                            padding: const EdgeInsets.all(12), // Отступы
                            itemCount: state.history.length, // Количество записей
                            separatorBuilder: (_, __) => const Divider(height: 1), // Разделитель
                            itemBuilder: (ctx, i) {      // Построитель строки
                              final h = state.history[i]; // Запись аудита
                              return ListTile(           // Элемент списка истории
                                leading: const CircleAvatar( // Круглая иконка
                                  radius: 16,            // Радиус
                                  backgroundColor: Colors.blueGrey, // Фон
                                  child: Icon(Icons.update, size: 18, color: Colors.white), // Иконка
                                ),                       // Завершение CircleAvatar
                                title: Text(h.history.details ?? 'Статус: ${h.history.newStatus}'), // Описание
                                subtitle: Text('Автор: ${h.userName} • ${DateFormatter.formatDateTime(h.history.changedAt)}'), // Автор и дата
                              );                         // Завершение ListTile
                            },                           // Завершение itemBuilder
                          ),                             // Завершение ListView.separated

                    // Вкладка 2: Комментарии с проверкой авторства при удалении (п. 2.5)
                    Scaffold(                            // Scaffold вкладки комментариев
                      body: state.comments.isEmpty       // Проверка комментариев
                          ? const Center(child: Text('Комментариев пока нет')) // Пусто
                          : ListView.builder(            // Список комментариев
                              padding: const EdgeInsets.all(12), // Отступы
                              itemCount: state.comments.length, // Число комментариев
                              itemBuilder: (ctx, i) {    // Построитель
                                final c = state.comments[i]; // Комментарий
                                return Card(             // Карточка комментария
                                  child: ListTile(       // ListTile
                                    title: Text(c.comment.content), // Текст комментария
                                    subtitle: Text('${c.authorName} • ${DateFormatter.formatDateTime(c.comment.createdAt)}'), // Автор и время
                                    trailing: IconButton( // Кнопка удаления комментария
                                      icon: const Icon(Icons.delete_outline, color: Colors.red), // Иконка
                                      tooltip: 'Удалить комментарий (только автор)', // Подсказка
                                      onPressed: () {    // Удаление
                                        // Передаем authorId для валидации правила "Удалять может только автор"
                                        context.read<TaskDetailBloc>().add( // В BLoC
                                          DeleteCommentEvent( // Событие удаления
                                            commentId: c.comment.id, // ID комментария
                                            currentUserId: c.comment.authorId, // Автор
                                          ),             // Завершение DeleteCommentEvent
                                        );               // Завершение add
                                      },                 // Завершение onPressed
                                    ),                   // Завершение IconButton
                                  ),                     // Завершение ListTile
                                );                       // Завершение Card
                              },                         // Завершение itemBuilder
                            ),                           // Завершение ListView.builder
                      floatingActionButton: FloatingActionButton.small( // Кнопка добавления комментария
                        onPressed: () => _showAddCommentDialog(context, task.id), // Открытие формы
                        child: const Icon(Icons.add_comment), // Иконка
                      ),                                 // Завершение FAB
                    ),                                   // Завершение Scaffold комментариев

                    // Вкладка 3: Прикрепленные файлы-вложения (п. 2.6)
                    Scaffold(                            // Scaffold вложений
                      body: state.attachments.isEmpty    // Проверка вложений
                          ? const Center(child: Text('Вложений нет')) // Пусто
                          : ListView.builder(            // Список файлов
                              padding: const EdgeInsets.all(12), // Отступы
                              itemCount: state.attachments.length, // Количество файлов
                              itemBuilder: (ctx, i) {    // Построитель
                                final a = state.attachments[i]; // Вложение
                                return Card(             // Карточка файла
                                  child: ListTile(       // ListTile
                                    leading: const Icon(Icons.insert_drive_file, color: Colors.blue), // Иконка файла
                                    title: Text(a.fileName), // Имя файла
                                    subtitle: Text('Путь: ${a.filePath}\nДобавлен: ${DateFormatter.formatDateTime(a.createdAt)}'), // Путь и дата
                                    trailing: IconButton( // Кнопка удаления файла
                                      icon: const Icon(Icons.delete_outline, color: Colors.red), // Иконка корзины
                                      onPressed: () => context.read<TaskDetailBloc>().add(DeleteAttachmentEvent(a.id)), // Удаление
                                    ),                   // Завершение IconButton
                                  ),                     // Завершение ListTile
                                );                       // Завершение Card
                              },                         // Завершение itemBuilder
                            ),                           // Завершение ListView.builder
                      floatingActionButton: FloatingActionButton.small( // Кнопка добавления файла
                        onPressed: () => _showAddAttachmentDialog(context, task.id), // Открытие формы
                        child: const Icon(Icons.attach_file), // Иконка скрепки
                      ),                                 // Завершение FAB
                    ),                                   // Завершение Scaffold вложений
                  ],                                     // Завершение children TabBarView
                ),                                       // Завершение TabBarView
              ),                                         // Завершение Expanded
            ],                                           // Завершение children главной Column
          ),                                             // Завершение Column
        );                                               // Завершение Scaffold
      },                                                 // Завершение builder
    );                                                   // Завершение BlocConsumer
  }                                                      // Завершение build
}                                                        // Конец класса _TaskDetailViewState

