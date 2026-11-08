import 'package:flutter/material.dart';                  // Базовые компоненты Flutter Material
import 'package:flutter_bloc/flutter_bloc.dart';            // Управление состоянием BLoC
import '../../bloc/users/users_bloc.dart';                // BLoC пользователей
import '../../bloc/users/users_event.dart';               // События пользователей
import '../../bloc/users/users_state.dart';               // Состояния пользователей
import '../../core/utils/date_formatter.dart';           // Утилита форматирования дат
import '../../database/app_database.dart';               // Сущности Drift базы данных
import '../../repositories/user_repository.dart';          // Репозиторий пользователей
import '../widgets/confirm_dialog.dart';                 // Диалог подтверждения

// Экран управления пользователями: список, создание, редактирование, удаление и задачи (п. 2.1)
class UsersScreen extends StatefulWidget {                 // Экран управления пользователями
  const UsersScreen({super.key});                        // Конструктор

  @override                                              // Создание состояния
  State<UsersScreen> createState() => _UsersScreenState(); // Привязка State
}                                                        // Конец UsersScreen

class _UsersScreenState extends State<UsersScreen> {     // Состояние экрана
  @override                                              // Инициализация
  void initState() {                                     // initState
    super.initState();                                   // Базовый initState
    context.read<UsersBloc>().add(const LoadUsersEvent()); // Подписка на реактивный поток пользователей
  }                                                      // Завершение initState

  // Диалог создания или редактирования пользователя
  void _showUserDialog(BuildContext context, {UserEntry? user}) { // Форма пользователя
    final isEditing = user != null;                      // Признак редактирования
    final nameCtrl = TextEditingController(text: isEditing ? user.name : ''); // Имя
    final emailCtrl = TextEditingController(text: isEditing ? user.email : ''); // Email
    final formKey = GlobalKey<FormState>();              // Ключ валидации

    showDialog(                                          // Открытие диалога
      context: context,                                  // Контекст
      builder: (dlgCtx) => AlertDialog(                  // AlertDialog
        title: Text(isEditing ? 'Редактировать пользователя' : 'Новый пользователь'), // Заголовок
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // Скругление
        content: Form(                                   // Форма ввода
          key: formKey,                                  // Ключ формы
          child: Column(                                 // Колонка полей
            mainAxisSize: MainAxisSize.min,              // Размер
            children: [                                  // Поля
              TextFormField(                             // Имя пользователя
                controller: nameCtrl,                    // Контроллер
                decoration: const InputDecoration(labelText: 'Имя и фамилия *'), // Метка
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Введите имя' : null, // Валидация
              ),                                         // Завершение TextFormField
              const SizedBox(height: 12),                // Отступ
              TextFormField(                             // Email пользователя
                controller: emailCtrl,                   // Контроллер
                decoration: const InputDecoration(labelText: 'Email адрес *'), // Метка
                keyboardType: TextInputType.emailAddress,// Клавиатура email
                validator: (v) {                         // Валидатор email
                  if (v == null || v.trim().isEmpty) return 'Введите email'; // Пусто
                  if (!v.contains('@') || !v.contains('.')) return 'Некорректный email'; // Формат
                  return null;                           // Корректно
                },                                       // Завершение validator
              ),                                         // Завершение TextFormField
            ],                                           // Завершение children
          ),                                             // Завершение Column
        ),                                               // Завершение Form
        actions: [                                       // Кнопки
          TextButton(onPressed: () => Navigator.pop(dlgCtx), child: const Text('Отмена')), // Отмена
          ElevatedButton(                                // Сохранить
            onPressed: () {                              // Нажатие кнопки
              if (formKey.currentState!.validate()) {    // Валидация
                if (isEditing) {                         // Редактирование
                  context.read<UsersBloc>().add(         // В BLoC
                    UpdateUserEvent(id: user.id, name: nameCtrl.text, email: emailCtrl.text), // Событие
                  );                                     // Завершение add
                } else {                                 // Создание
                  context.read<UsersBloc>().add(         // В BLoC
                    CreateUserEvent(name: nameCtrl.text, email: emailCtrl.text), // Событие создания
                  );                                     // Завершение add
                }                                        // Конец if
                Navigator.pop(dlgCtx);                   // Закрытие диалога
              }                                          // Конец if validate
            },                                           // Завершение onPressed
            child: Text(isEditing ? 'Сохранить' : 'Создать'), // Текст кнопки
          ),                                             // Завершение ElevatedButton
        ],                                               // Завершение actions
      ),                                                 // Завершение AlertDialog
    );                                                   // Завершение showDialog
  }                                                      // Конец _showUserDialog

  // Диалог просмотра задач, назначенных конкретному пользователю (п. 2.1)
  void _showUserTasksDialog(BuildContext context, UserEntry user) { // Задачи пользователя
    final userRepo = context.read<UserRepository>();     // Репозиторий пользователей
    showDialog(                                          // Открытие диалога
      context: context,                                  // Контекст
      builder: (ctx) => AlertDialog(                     // AlertDialog
        title: Text('Задачи: ${user.name}'),             // Заголовок с именем
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // Скругление
        content: SizedBox(                               // Фиксированный размер для скролла
          width: double.maxFinite,                       // На всю ширину
          child: FutureBuilder<List<TaskEntry>>(         // Загрузка задач пользователя из SQLite
            future: userRepo.getTasksForUser(user.id),   // Вызов репозитория
            builder: (context, snapshot) {               // Построитель
              if (snapshot.connectionState == ConnectionState.waiting) { // Загрузка
                return const Center(child: CircularProgressIndicator()); // Спиннер
              }                                          // Конец if
              final tasks = snapshot.data ?? [];         // Список задач
              if (tasks.isEmpty) {                       // Если нет задач
                return const Padding(                    // Отступ
                  padding: EdgeInsets.all(16),           // Отступ 16dp
                  child: Center(child: Text('У пользователя нет активных задач')), // Текст
                );                                       // Завершение Padding
              }                                          // Конец if

              return ListView.separated(                 // Список задач
                shrinkWrap: true,                        // По размеру контента
                itemCount: tasks.length,                 // Число задач
                separatorBuilder: (_, __) => const Divider(height: 1), // Разделитель
                itemBuilder: (ctx, i) {                  // Построитель строки
                  final t = tasks[i];                    // Задача
                  return ListTile(                       // ListTile
                    contentPadding: EdgeInsets.zero,     // Без отступов
                    title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w600)), // Имя задачи
                    subtitle: Text('Дедлайн: ${DateFormatter.formatDate(t.deadline)} • Статус: ${t.status.displayName}'), // Дедлайн и статус
                  );                                     // Завершение ListTile
                },                                       // Завершение itemBuilder
              );                                         // Завершение ListView.separated
            },                                           // Завершение builder
          ),                                             // Завершение FutureBuilder
        ),                                               // Завершение SizedBox
        actions: [                                       // Кнопки
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Закрыть')), // Закрыть
        ],                                               // Завершение actions
      ),                                                 // Завершение AlertDialog
    );                                                   // Завершение showDialog
  }                                                      // Конец _showUserTasksDialog

  @override                                              // Построение экрана пользователей
  Widget build(BuildContext context) {                   // Метод build
    return Scaffold(                                     // Основной экран
      appBar: AppBar(                                    // Панель AppBar
        title: const Text('Пользователи'),               // Заголовок
      ),                                                 // Завершение AppBar
      body: BlocConsumer<UsersBloc, UsersState>(         // Слушатель и строитель состояния пользователей
        listener: (context, state) {                     // Обработчик сообщений
          if (state.errorMessage != null) {              // Ошибка (например: Запрещено удалять, есть активные задачи)
            ScaffoldMessenger.of(context).showSnackBar(  // Показ сообщения об ошибке
              SnackBar(content: Text(state.errorMessage!), backgroundColor: Colors.red, duration: const Duration(seconds: 4)), // Снекбар
            );                                           // Завершение showSnackBar
          }                                              // Конец if
          if (state.successMessage != null) {            // Успешное действие
            ScaffoldMessenger.of(context).showSnackBar(  // Показ сообщения об успехе
              SnackBar(content: Text(state.successMessage!), backgroundColor: Colors.green), // Снекбар
            );                                           // Завершение showSnackBar
          }                                              // Конец if
        },                                               // Завершение listener
        builder: (context, state) {                      // Построитель UI
          if (state.isLoading && state.users.isEmpty) {  // Начальная загрузка
            return const Center(child: CircularProgressIndicator()); // Спиннер
          }                                              // Конец if
          if (state.users.isEmpty) {                     // Список пуст
            return const Center(child: Text('Пользователи не найдены')); // Сообщение
          }                                              // Конец if

          return ListView.separated(                     // Список пользователей
            padding: const EdgeInsets.symmetric(vertical: 8), // Отступы
            itemCount: state.users.length,               // Количество пользователей
            separatorBuilder: (_, __) => const Divider(height: 1), // Разделитель
            itemBuilder: (ctx, index) {                  // Построитель строки
              final user = state.users[index];           // Пользователь
              return ListTile(                           // ListTile пользователя
                leading: CircleAvatar(                   // Аватар
                  backgroundColor: Colors.blue.shade100, // Фон
                  child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?'), // Первая буква
                ),                                       // Завершение CircleAvatar
                title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold)), // Имя
                subtitle: Text('${user.email}\nРегистрация: ${DateFormatter.formatDate(user.registrationDate)}'), // Email и дата
                isThreeLine: true,                       // 3 строки
                trailing: Row(                           // Кнопки действий
                  mainAxisSize: MainAxisSize.min,        // Размер по контенту
                  children: [                            // Действия
                    IconButton(                          // Кнопка просмотра задач пользователя
                      icon: const Icon(Icons.assignment_outlined, color: Colors.blue), // Иконка
                      tooltip: 'Посмотреть задачи пользователя', // Подсказка
                      onPressed: () => _showUserTasksDialog(context, user), // Открытие диалога задач
                    ),                                   // Завершение IconButton
                    IconButton(                          // Кнопка редактирования
                      icon: const Icon(Icons.edit_outlined), // Иконка
                      tooltip: 'Редактировать',          // Подсказка
                      onPressed: () => _showUserDialog(context, user: user), // Форма редактирования
                    ),                                   // Завершение IconButton
                    IconButton(                          // Кнопка удаления с контролем активных задач (п. 2.1)
                      icon: const Icon(Icons.delete_outline, color: Colors.red), // Иконка
                      tooltip: 'Удалить пользователя',   // Подсказка
                      onPressed: () async {              // Удаление
                        final confirm = await ConfirmDialog.show( // Диалог подтверждения
                          context,                       // Контекст
                          title: 'Удалить пользователя?',// Заголовок
                          message: 'Пользователь "${user.name}" будет удален (если у него нет незавершенных задач).', // Текст
                        );                               // Завершение show
                        if (confirm && context.mounted) { // Подтверждено
                          context.read<UsersBloc>().add(DeleteUserEvent(user.id)); // Удаление
                        }                                // Конец if
                      },                                 // Завершение onPressed
                    ),                                   // Завершение IconButton
                  ],                                     // Завершение children Row
                ),                                       // Завершение Row
              );                                         // Завершение ListTile
            },                                           // Завершение itemBuilder
          );                                             // Завершение ListView.separated
        },                                               // Завершение builder
      ),                                                 // Завершение BlocConsumer
      floatingActionButton: FloatingActionButton.extended( // Кнопка добавления пользователя
        onPressed: () => _showUserDialog(context),       // Открытие диалога
        icon: const Icon(Icons.person_add),              // Иконка
        label: const Text('Добавить пользователя'),      // Текст
      ),                                                 // Завершение FAB
    );                                                   // Завершение Scaffold
  }                                                      // Завершение build
}                                                        // Конец класса _UsersScreenState

