import 'package:flutter/material.dart';                  // Базовые UI-компоненты Flutter Material
import 'package:flutter_bloc/flutter_bloc.dart';            // Управление состоянием BLoC
import '../../bloc/project_detail/project_detail_bloc.dart'; // BLoC детального экрана проекта
import '../../bloc/project_detail/project_detail_event.dart'; // События проектной команды
import '../../bloc/project_detail/project_detail_state.dart'; // Состояния команды проекта
import '../../bloc/tasks/tasks_bloc.dart';                // BLoC задач
import '../../bloc/tasks/tasks_event.dart';               // События задач
import '../../core/utils/date_formatter.dart';           // Утилита форматирования дат
import '../../models/project_role.dart';                    // Перечисление ролей проекта
import '../../models/task_filter.dart';                  // Модель фильтра
import '../../repositories/project_repository.dart';       // Репозиторий проектов
import '../../repositories/task_repository.dart';          // Репозиторий задач
import '../../repositories/user_repository.dart';          // Репозиторий пользователей
import '../widgets/confirm_dialog.dart';                 // Диалог подтверждения
import '../widgets/task_card.dart';                      // Виджет карточки задачи
import 'task_detail_screen.dart';                        // Экран детального просмотра задачи

// Экран деталей проекта, управления составом команды, ролями и задачами (п. 2.2)
class ProjectDetailScreen extends StatelessWidget {      // Виджет экрана проекта
  final int projectId;                                   // ID просматриваемого проекта

  const ProjectDetailScreen({super.key, required this.projectId}); // Конструктор

  @override                                              // Построение с внедрением BLoC
  Widget build(BuildContext context) {                   // Метод build
    return BlocProvider(                                 // Локальный провайдер ProjectDetailBloc
      create: (ctx) => ProjectDetailBloc(                // Инициализация BLoC
        projectRepository: ctx.read<ProjectRepository>(), // Репозиторий проектов
        userRepository: ctx.read<UserRepository>(),      // Репозиторий пользователей
      )..add(LoadProjectDetailEvent(projectId)),         // Запуск начальной загрузки
      child: _ProjectDetailView(projectId: projectId),   // Дочернее отображение
    );                                                   // Завершение BlocProvider
  }                                                      // Завершение build
}                                                        // Конец ProjectDetailScreen

class _ProjectDetailView extends StatelessWidget {        // Внутреннее отображение с вкладками
  final int projectId;                                   // ID проекта

  const _ProjectDetailView({required this.projectId});   // Конструктор

  // Диалог добавления участника в проект с назначением роли (п. 2.2, 5.4)
  void _showAddMemberDialog(BuildContext context, ProjectDetailState state) { // Форма добавления участника
    final existingUserIds = state.members.map((m) => m.userId).toSet(); // Множество ID уже добавленных участников
    final availableUsers = state.allUsers.where((u) => !existingUserIds.contains(u.id)).toList(); // Доступные для добавления

    if (availableUsers.isEmpty) {                        // Если некого добавлять
      ScaffoldMessenger.of(context).showSnackBar(        // Показ сообщения
        const SnackBar(content: Text('Все зарегистрированные пользователи уже состоят в этом проекте!')), // Текст
      );                                                 // Завершение showSnackBar
      return;                                            // Выход
    }                                                    // Конец проверки

    int selectedUserId = availableUsers.first.id;        // Пользователь по умолчанию
    ProjectRole selectedRole = ProjectRole.member;       // Роль по умолчанию — member

    showDialog(                                          // Открытие модального окна
      context: context,                                  // Контекст
      builder: (dlgCtx) => StatefulBuilder(              // StatefulBuilder
        builder: (ctx, setDlgState) => AlertDialog(      // AlertDialog
          title: const Text('Добавить участника'),       // Заголовок
          content: Column(                               // Колонка
            mainAxisSize: MainAxisSize.min,              // Размер
            children: [                                  // Поля
              DropdownButtonFormField<int>(              // Выбор пользователя
                value: selectedUserId,                   // Выбранный ID
                decoration: const InputDecoration(labelText: 'Пользователь'), // Метка
                items: availableUsers.map((u) => DropdownMenuItem( // Элементы
                  value: u.id,                           // ID
                  child: Text('${u.name} (${u.email})'), // Имя и email
                )).toList(),                             // Завершение map
                onChanged: (val) { if (val != null) setDlgState(() => selectedUserId = val); }, // Смена
              ),                                         // Завершение Dropdown
              const SizedBox(height: 12),                // Отступ
              DropdownButtonFormField<ProjectRole>(      // Выбор роли
                value: selectedRole,                     // Роль
                decoration: const InputDecoration(labelText: 'Роль в проекте'), // Метка
                items: ProjectRole.values.map((r) => DropdownMenuItem( // Список ролей
                  value: r,                              // Значение
                  child: Text(r.displayName),            // Имя роли
                )).toList(),                             // Завершение map
                onChanged: (val) { if (val != null) setDlgState(() => selectedRole = val); }, // Смена
              ),                                         // Завершение Dropdown
            ],                                           // Завершение children
          ),                                             // Завершение Column
          actions: [                                     // Кнопки
            TextButton(onPressed: () => Navigator.pop(dlgCtx), child: const Text('Отмена')), // Отмена
            ElevatedButton(                              // Добавить
              onPressed: () {                            // Нажатие
                context.read<ProjectDetailBloc>().add(   // В BLoC
                  AddMemberEvent(                        // Событие добавления
                    projectId: projectId,                // Проект
                    userId: selectedUserId,              // Пользователь
                    role: selectedRole,                  // Роль
                  ),                                     // Завершение AddMemberEvent
                );                                       // Завершение add
                Navigator.pop(dlgCtx);                   // Закрытие
              },                                         // Завершение onPressed
              child: const Text('Добавить'),             // Текст
            ),                                           // Завершение ElevatedButton
          ],                                             // Завершение actions
        ),                                               // Завершение AlertDialog
      ),                                                 // Завершение StatefulBuilder
    );                                                   // Завершение showDialog
  }                                                      // Конец _showAddMemberDialog

  // Диалог смены роли участника в команде
  void _showChangeRoleDialog(BuildContext context, int userId, ProjectRole currentRole) { // Форма смены роли
    ProjectRole newRole = currentRole;                   // Новая выбранная роль
    showDialog(                                          // Диалог
      context: context,                                  // Контекст
      builder: (dlgCtx) => StatefulBuilder(              // StatefulBuilder
        builder: (ctx, setDlgState) => AlertDialog(      // AlertDialog
          title: const Text('Изменить роль участника'),  // Заголовок
          content: DropdownButtonFormField<ProjectRole>( // Выпадающий список ролей
            value: newRole,                              // Текущая
            decoration: const InputDecoration(labelText: 'Новая роль'), // Метка
            items: ProjectRole.values.map((r) => DropdownMenuItem(value: r, child: Text(r.displayName))).toList(), // Список
            onChanged: (val) { if (val != null) setDlgState(() => newRole = val); }, // Обновление
          ),                                             // Завершение Dropdown
          actions: [                                     // Кнопки
            TextButton(onPressed: () => Navigator.pop(dlgCtx), child: const Text('Отмена')), // Отмена
            ElevatedButton(                              // Сохранить
              onPressed: () {                            // Клик
                context.read<ProjectDetailBloc>().add(   // В BLoC
                  UpdateMemberRoleEvent(projectId: projectId, userId: userId, newRole: newRole), // Событие
                );                                       // Завершение add
                Navigator.pop(dlgCtx);                   // Закрытие
              },                                         // Завершение onPressed
              child: const Text('Сохранить'),            // Текст кнопки
            ),                                           // Завершение ElevatedButton
          ],                                             // Завершение actions
        ),                                               // Завершение AlertDialog
      ),                                                 // Завершение StatefulBuilder
    );                                                   // Завершение showDialog
  }                                                      // Конец _showChangeRoleDialog

  @override                                              // Построение верстки экрана
  Widget build(BuildContext context) {                   // Метод build
    return DefaultTabController(                         // Контейнер с двумя табами: Участники и Задачи
      length: 2,                                         // 2 вкладки
      child: BlocConsumer<ProjectDetailBloc, ProjectDetailState>( // Слушатель BLoC
        listener: (context, state) {                     // Уведомления
          if (state.errorMessage != null) {              // Ошибка
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.errorMessage!), backgroundColor: Colors.red)); // Снекбар
          }                                              // Конец if
          if (state.successMessage != null) {            // Успех
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.successMessage!), backgroundColor: Colors.green)); // Снекбар
          }                                              // Конец if
        },                                               // Завершение listener
        builder: (context, state) {                      // Построитель UI
          if (state.isLoading && state.project == null) {// Загрузка
            return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator())); // Спиннер
          }                                              // Конец if
          if (state.project == null) {                   // Проект не найден
            return Scaffold(appBar: AppBar(), body: const Center(child: Text('Проект не найден'))); // Ошибка
          }                                              // Конец if

          final project = state.project!;                // Данные проекта

          return Scaffold(                               // Корневой Scaffold
            appBar: AppBar(                              // Верхняя панель
              title: Text(project.name),                 // Имя проекта
              bottom: const TabBar(                      // Табы
                tabs: [                                  // Вкладки
                  Tab(icon: Icon(Icons.people), text: 'Участники'), // Вкладка участников
                  Tab(icon: Icon(Icons.task_alt), text: 'Задачи проекта'), // Вкладка задач
                ],                                       // Завершение tabs
              ),                                         // Завершение bottom
            ),                                           // Завершение AppBar
            body: TabBarView(                            // Содержимое вкладок
              children: [                                // 2 экрана
                // Вкладка 1: Команда проекта и управление ролями (п. 2.2)
                Scaffold(                                // Scaffold для участников
                  body: state.members.isEmpty            // Проверка наличия участников
                      ? const Center(child: Text('В проекте пока нет участников')) // Пусто
                      : ListView.separated(              // Список участников
                          padding: const EdgeInsets.all(8), // Отступы
                          itemCount: state.members.length, // Число участников
                          separatorBuilder: (_, __) => const Divider(height: 1), // Разделитель
                          itemBuilder: (ctx, i) {        // Построитель строки
                            final m = state.members[i];  // Участник
                            return ListTile(             // ListTile
                              leading: CircleAvatar(     // Аватар
                                backgroundColor: Colors.blue.shade100, // Фон
                                child: Text(m.userName.isNotEmpty ? m.userName[0].toUpperCase() : '?'), // Первая буква имени
                              ),                         // Завершение CircleAvatar
                              title: Text(m.userName, style: const TextStyle(fontWeight: FontWeight.bold)), // Имя
                              subtitle: Text('${m.userEmail}\nВ команде с: ${DateFormatter.formatDate(m.joinedAt)}'), // Email и дата
                              trailing: Row(             // Действия с участником
                                mainAxisSize: MainAxisSize.min, // Минимальный размер
                                children: [              // Элементы
                                  // Бейдж роли с возможностью смены
                                  ActionChip(            // Чип роли
                                    label: Text(m.role.displayName), // Имя роли
                                    onPressed: () => _showChangeRoleDialog(context, m.userId, m.role), // Смена роли
                                  ),                     // Завершение ActionChip
                                  IconButton(            // Кнопка исключения из проекта
                                    icon: const Icon(Icons.person_remove_outlined, color: Colors.red), // Иконка
                                    tooltip: 'Исключить из проекта', // Подсказка
                                    onPressed: () async { // Исключение
                                      final confirm = await ConfirmDialog.show( // Диалог подтверждения
                                        context,         // Контекст
                                        title: 'Исключить участника?', // Заголовок
                                        message: 'Пользователь "${m.userName}" будет удален из команды этого проекта.', // Текст
                                        confirmLabel: 'Исключить', // Кнопка
                                      );                 // Завершение show
                                      if (confirm && context.mounted) { // Подтверждено
                                        context.read<ProjectDetailBloc>().add( // В BLoC
                                          RemoveMemberEvent(projectId: projectId, userId: m.userId), // Удаление
                                        );               // Завершение add
                                      }                  // Конец if
                                    },                   // Завершение onPressed
                                  ),                     // Завершение IconButton
                                ],                       // Завершение children
                              ),                         // Завершение Row
                            );                           // Завершение ListTile
                          },                             // Завершение itemBuilder
                        ),                               // Завершение ListView.separated
                  floatingActionButton: FloatingActionButton.extended( // Кнопка добавления участника
                    onPressed: () => _showAddMemberDialog(context, state), // Открытие диалога
                    icon: const Icon(Icons.person_add),  // Иконка
                    label: const Text('Добавить участника'), // Текст
                  ),                                     // Завершение FAB
                ),                                       // Завершение Scaffold участников

                // Вкладка 2: Задачи данного проекта (п. 2.2)
                _ProjectTasksView(projectId: projectId), // Отдельный виджет списка задач проекта
              ],                                         // Завершение children TabBarView
            ),                                           // Завершение TabBarView
          );                                             // Завершение Scaffold
        },                                               // Завершение builder
      ),                                                 // Завершение BlocConsumer
    );                                                   // Завершение DefaultTabController
  }                                                      // Завершение build
}                                                        // Конец класса _ProjectDetailView

// Виджет списка задач конкретного проекта с реактивным обновлением
class _ProjectTasksView extends StatelessWidget {        // Список задач проекта
  final int projectId;                                   // ID проекта

  const _ProjectTasksView({required this.projectId});    // Конструктор

  @override                                              // Построение списка
  Widget build(BuildContext context) {                   // Метод build
    final taskRepo = context.read<TaskRepository>();     // Репозиторий задач
    // Реактивная подписка на задачи этого проекта через watchTasks
    return StreamBuilder(                                // StreamBuilder на поток задач
      stream: taskRepo.watchTasks(TaskFilter(projectId: projectId)), // Фильтр по текущему проекту
      builder: (context, snapshot) {                     // Построитель
        if (snapshot.connectionState == ConnectionState.waiting) { // Загрузка
          return const Center(child: CircularProgressIndicator()); // Спиннер
        }                                                // Конец if
        final tasks = snapshot.data ?? [];               // Список задач
        if (tasks.isEmpty) {                             // Если задач нет
          return const Center(child: Text('В этом проекте пока нет задач')); // Текст
        }                                                // Конец if

        return ListView.builder(                         // Список задач проекта
          padding: const EdgeInsets.symmetric(vertical: 8), // Отступы
          itemCount: tasks.length,                       // Количество задач
          itemBuilder: (ctx, i) {                        // Построитель карточки
            final taskWithDetails = tasks[i];            // Задача
            return TaskCard(                             // Карточка задачи
              taskWithDetails: taskWithDetails,          // Данные
              onTap: () {                                // Тап
                Navigator.of(context).push(              // Переход в детали задачи
                  MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: taskWithDetails.task.id)), // Экран
                );                                       // Завершение push
              },                                         // Завершение onTap
              onStatusChanged: (newSt) {                 // Смена статуса
                context.read<TasksBloc>().add(           // В BLoC
                  QuickChangeStatusEvent(taskId: taskWithDetails.task.id, newStatus: newSt), // Смена
                );                                       // Завершение add
              },                                         // Завершение onStatusChanged
              onUndo: () {                               // Undo
                context.read<TasksBloc>().add(UndoLastStatusEvent(taskId: taskWithDetails.task.id)); // Undo
              },                                         // Завершение onUndo
              onDelete: () {                             // Удаление
                context.read<TasksBloc>().add(SoftDeleteTaskEvent(taskWithDetails.task.id)); // Soft delete
              },                                         // Завершение onDelete
            );                                           // Завершение TaskCard
          },                                             // Завершение itemBuilder
        );                                               // Завершение ListView.builder
      },                                                 // Завершение builder
    );                                                   // Завершение StreamBuilder
  }                                                      // Завершение build
}                                                        // Конец класса _ProjectTasksView

