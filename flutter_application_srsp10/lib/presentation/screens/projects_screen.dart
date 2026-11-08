import 'package:flutter/material.dart';                  // Базовые компоненты Flutter Material
import 'package:flutter_bloc/flutter_bloc.dart';            // Управление состоянием BLoC
import '../../bloc/projects/projects_bloc.dart';          // BLoC проектов
import '../../bloc/projects/projects_event.dart';         // События проектов
import '../../bloc/projects/projects_state.dart';         // Состояния проектов
import '../../core/utils/date_formatter.dart';           // Форматирование дат
import '../../models/project_status.dart';                  // Перечисление статусов проекта
import '../widgets/confirm_dialog.dart';                 // Диалог подтверждения
import 'project_detail_screen.dart';                      // Экран деталей проекта и участников

// Экран каталога проектов: просмотр, создание, редактирование и удаление (п. 2.2)
class ProjectsScreen extends StatefulWidget {            // Виджет списка проектов
  const ProjectsScreen({super.key});                     // Конструктор

  @override                                              // Создание состояния
  State<ProjectsScreen> createState() => _ProjectsScreenState(); // Привязка State
}                                                        // Конец ProjectsScreen

class _ProjectsScreenState extends State<ProjectsScreen> { // Состояние экрана проектов
  @override                                              // Инициализация
  void initState() {                                     // initState
    super.initState();                                   // Базовый initState
    context.read<ProjectsBloc>().add(const LoadProjectsEvent()); // Реактивная загрузка проектов
  }                                                      // Завершение initState

  // Диалог создания или редактирования проекта
  void _showProjectDialog(BuildContext context, {dynamic project}) { // Форма проекта
    final isEditing = project != null;                   // Признак редактирования
    final nameCtrl = TextEditingController(text: isEditing ? project.name : ''); // Название
    final descCtrl = TextEditingController(text: isEditing ? project.description : ''); // Описание
    ProjectStatus status = isEditing ? project.status : ProjectStatus.active; // Статус
    DateTime? completionDate = isEditing ? project.completionDate : null; // Дедлайн проекта
    final formKey = GlobalKey<FormState>();              // Ключ формы

    showDialog(                                          // Открытие диалога
      context: context,                                  // Контекст
      builder: (dlgCtx) => StatefulBuilder(              // StatefulBuilder
        builder: (ctx, setDlgState) => AlertDialog(      // AlertDialog
          title: Text(isEditing ? 'Редактировать проект' : 'Новый проект'), // Заголовок
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // Скругление
          content: SingleChildScrollView(                // Скролл
            child: Form(                                 // Форма
              key: formKey,                              // Ключ
              child: Column(                             // Колонка
                mainAxisSize: MainAxisSize.min,          // Размер
                children: [                              // Поля
                  TextFormField(                         // Название проекта
                    controller: nameCtrl,                // Контроллер
                    decoration: const InputDecoration(labelText: 'Название проекта *'), // Метка
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Введите название' : null, // Валидация
                  ),                                     // Завершение TextFormField
                  const SizedBox(height: 12),            // Отступ
                  TextFormField(                         // Описание проекта
                    controller: descCtrl,                // Контроллер
                    decoration: const InputDecoration(labelText: 'Описание проекта'), // Метка
                    maxLines: 3,                         // 3 строки
                  ),                                     // Завершение TextFormField
                  const SizedBox(height: 12),            // Отступ
                  DropdownButtonFormField<ProjectStatus>(// Выбор статуса проекта
                    value: status,                       // Текущий статус
                    decoration: const InputDecoration(labelText: 'Статус проекта'), // Метка
                    items: ProjectStatus.values.map((st) => DropdownMenuItem( // Элементы
                      value: st,                         // Значение
                      child: Text(st.displayName),       // Имя
                    )).toList(),                         // Завершение map
                    onChanged: (val) { if (val != null) setDlgState(() => status = val); }, // Смена
                  ),                                     // Завершение Dropdown
                  const SizedBox(height: 12),            // Отступ
                  ListTile(                              // Дата дедлайна проекта
                    contentPadding: EdgeInsets.zero,     // Без отступов
                    title: Text(completionDate != null   // Отображение дедлайна
                        ? 'Срок: ${DateFormatter.formatDate(completionDate)}' // Дата
                        : 'Срок завершения: не задан'),  // Не задан
                    trailing: const Icon(Icons.calendar_today, color: Colors.blue), // Иконка
                    onTap: () async {                    // Выбор даты
                      final picked = await showDatePicker(context: context, initialDate: completionDate ?? DateTime.now().add(const Duration(days: 30)), firstDate: DateTime(2020), lastDate: DateTime(2035)); // Выбор
                      if (picked != null) setDlgState(() => completionDate = picked); // Обновление
                    },                                   // Завершение onTap
                  ),                                     // Завершение ListTile
                ],                                       // Завершение children
              ),                                         // Завершение Column
            ),                                           // Завершение Form
          ),                                             // Завершение SingleChildScrollView
          actions: [                                     // Кнопки
            TextButton(onPressed: () => Navigator.pop(dlgCtx), child: const Text('Отмена')), // Отмена
            ElevatedButton(                              // Сохранить
                onPressed: () {                          // Клик
                  if (formKey.currentState!.validate()) {// Проверка валидации
                    if (isEditing) {                     // Если редактирование
                      context.read<ProjectsBloc>().add(  // В BLoC
                        UpdateProjectEvent(              // Событие обновления
                          id: project.id,                // ID проекта
                          name: nameCtrl.text,           // Имя
                          description: descCtrl.text,    // Описание
                          completionDate: completionDate,// Дедлайн
                          status: status,                // Статус
                        ),                               // Завершение UpdateProjectEvent
                      );                                 // Завершение add
                    } else {                             // Если создание
                      context.read<ProjectsBloc>().add(  // В BLoC
                        CreateProjectEvent(              // Событие создания
                          name: nameCtrl.text,           // Имя
                          description: descCtrl.text,    // Описание
                          completionDate: completionDate,// Дедлайн
                          status: status,                // Статус
                        ),                               // Завершение CreateProjectEvent
                      );                                 // Завершение add
                    }                                    // Конец if isEditing
                    Navigator.pop(dlgCtx);               // Закрытие диалога
                  }                                      // Конец if validate
                },                                       // Завершение onPressed
                child: Text(isEditing ? 'Сохранить' : 'Создать'), // Текст кнопки
              ),                                         // Завершение ElevatedButton
            ],                                           // Завершение actions
          ),                                             // Завершение AlertDialog
        ),                                               // Завершение StatefulBuilder
      );                                                 // Завершение showDialog
  }                                                      // Конец _showProjectDialog

  @override                                              // Построение экрана
  Widget build(BuildContext context) {                   // Метод build
    return Scaffold(                                     // Основной экран
      appBar: AppBar(                                    // Панель AppBar
        title: const Text('Проекты'),                    // Заголовок
      ),                                                 // Завершение AppBar
      body: BlocConsumer<ProjectsBloc, ProjectsState>(   // Слушатель и строитель проектов
        listener: (context, state) {                     // Обработчик уведомлений
          if (state.errorMessage != null) {              // Ошибка
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.errorMessage!), backgroundColor: Colors.red)); // Снекбар
          }                                              // Конец if
          if (state.successMessage != null) {            // Успех
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.successMessage!), backgroundColor: Colors.green)); // Снекбар
          }                                              // Конец if
        },                                               // Завершение listener
        builder: (context, state) {                      // Построитель списка
          if (state.isLoading && state.projects.isEmpty) { // Загрузка
            return const Center(child: CircularProgressIndicator()); // Спиннер
          }                                              // Конец if
          if (state.projects.isEmpty) {                  // Пустой список
            return const Center(child: Text('Проекты еще не созданы')); // Сообщение
          }                                              // Конец if

          return ListView.builder(                       // Список карточек проектов
            padding: const EdgeInsets.symmetric(vertical: 8), // Отступы
            itemCount: state.projects.length,            // Количество проектов
            itemBuilder: (ctx, index) {                  // Построитель карточки
              final project = state.projects[index];     // Проект
              return Card(                               // Карточка проекта
                child: ListTile(                         // ListTile
                  title: Row(                            // Заголовок и статус
                    children: [                          // Элементы
                      Expanded(child: Text(project.name, style: const TextStyle(fontWeight: FontWeight.bold))), // Имя
                      Container(                         // Бейдж статуса проекта
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), // Отступы
                        decoration: BoxDecoration(       // Фон
                          color: project.status == ProjectStatus.active ? Colors.green.withOpacity(0.12) : Colors.grey.withOpacity(0.12), // Цвет фона
                          borderRadius: BorderRadius.circular(4), // Скругление
                        ),                               // Завершение BoxDecoration
                        child: Text(                     // Текст статуса
                          project.status.displayName,    // Имя статуса
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: project.status == ProjectStatus.active ? Colors.green : Colors.grey), // Стиль
                        ),                               // Завершение Text
                      ),                                 // Завершение Container
                    ],                                   // Завершение children
                  ),                                     // Завершение Row
                  subtitle: Column(                      // Подзаголовок
                    crossAxisAlignment: CrossAxisAlignment.start, // Влево
                    children: [                          // Элементы
                      if (project.description.isNotEmpty) ...[ // Описание
                        const SizedBox(height: 4),       // Отступ
                        Text(project.description, maxLines: 2, overflow: TextOverflow.ellipsis), // Текст
                      ],                                 // Завершение if
                      const SizedBox(height: 6),         // Отступ
                      Row(                               // Даты
                        children: [                      // Элементы
                          Text('Создан: ${DateFormatter.formatDate(project.createdAt)}', style: const TextStyle(fontSize: 11, color: Colors.grey)), // Дата создания
                          if (project.completionDate != null) ...[ // Дедлайн
                            const Text(' • ', style: TextStyle(fontSize: 11, color: Colors.grey)), // Точка
                            Text('Дедлайн: ${DateFormatter.formatDate(project.completionDate)}', style: const TextStyle(fontSize: 11, color: Colors.blueGrey)), // Дедлайн
                          ],                             // Завершение if
                        ],                               // Завершение children
                      ),                                 // Завершение Row
                    ],                                   // Завершение children Column
                  ),                                     // Завершение Column
                  trailing: PopupMenuButton<String>(     // Меню действий с проектом
                    onSelected: (val) async {            // Выбор пункта
                      if (val == 'edit') _showProjectDialog(context, project: project); // Редактировать
                      if (val == 'delete') {             // Удалить
                        final confirm = await ConfirmDialog.show( // Диалог подтверждения
                          context,                       // Контекст
                          title: 'Удалить проект "${project.name}"?', // Заголовок
                          message: 'Все задачи, участники и комментарии проекта будут удалены каскадно!', // Предупреждение
                        );                               // Завершение show
                        if (confirm && context.mounted) { // Если подтверждено
                          context.read<ProjectsBloc>().add(DeleteProjectEvent(project.id)); // Удаление
                        }                                // Конец if
                      }                                  // Конец if delete
                    },                                   // Завершение onSelected
                    itemBuilder: (ctx) => [              // Элементы меню
                      const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Редактировать')])), // Редактировать
                      const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, color: Colors.red, size: 18), SizedBox(width: 8), Text('Удалить', style: TextStyle(color: Colors.red))])), // Удалить
                    ],                                   // Завершение itemBuilder
                  ),                                     // Завершение PopupMenuButton
                  onTap: () {                            // Тап по карточке проекта
                    Navigator.of(context).push(          // Переход на детальный экран проекта
                      MaterialPageRoute(                 // Маршрут
                        builder: (_) => ProjectDetailScreen(projectId: project.id), // Экран деталей
                      ),                                 // Завершение MaterialPageRoute
                    );                                   // Завершение push
                  },                                     // Завершение onTap
                ),                                       // Завершение ListTile
              );                                         // Завершение Card
            },                                           // Завершение itemBuilder
          );                                             // Завершение ListView.builder
        },                                               // Завершение builder
      ),                                                 // Завершение BlocConsumer
      floatingActionButton: FloatingActionButton.extended( // Кнопка создания проекта
        onPressed: () => _showProjectDialog(context),    // Открытие формы создания
        icon: const Icon(Icons.add),                     // Иконка
        label: const Text('Создать проект'),             // Текст
      ),                                                 // Завершение FAB
    );                                                   // Завершение Scaffold
  }                                                      // Завершение build
}                                                        // Конец класса _ProjectsScreenState

