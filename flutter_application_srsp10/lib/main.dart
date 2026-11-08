import 'package:flutter/material.dart';                  // Material Design: базовые UI-компоненты
import 'package:flutter_bloc/flutter_bloc.dart';            // Управление состоянием с помощью BLoC и провайдеров
import 'bloc/benchmark/benchmark_bloc.dart';              // BLoC нагрузочного стресс-тестирования
import 'bloc/dashboard/dashboard_bloc.dart';              // BLoC аналитической панели дашборда
import 'bloc/projects/projects_bloc.dart';                // BLoC каталога проектов
import 'bloc/tasks/tasks_bloc.dart';                      // BLoC каталога задач с фильтрацией и пагинацией
import 'bloc/trash/trash_bloc.dart';                      // BLoC корзины удаленных задач (Soft Delete)
import 'bloc/users/users_bloc.dart';                      // BLoC управления пользователями
import 'core/theme/app_theme.dart';                       // Тема оформления приложения в стиле Material 3
import 'database/app_database.dart';                      // SQLite база данных через Drift с поддержкой реактивности
import 'presentation/screens/home_screen.dart';           // Главный экран приложения с навигационной панелью
import 'repositories/benchmark_repository.dart';          // Репозиторий для стресс-тестов производительности
import 'repositories/dashboard_repository.dart';          // Репозиторий расчета статистики прямыми SQL-запросами
import 'repositories/project_repository.dart';            // Репозиторий управления проектами и участниками
import 'repositories/task_repository.dart';               // Репозиторий задач: транзакции, история и корзина
import 'repositories/user_repository.dart';               // Репозиторий пользователей с валидацией целостности

void main() {                                            // Точка входа в Dart-приложение TaskFlow
  WidgetsFlutterBinding.ensureInitialized();              // Инициализация привязок движка Flutter перед асинхронными вызовами
  final database = AppDatabase();                         // Инициализируем синглтон SQLite базы данных Drift
  final userRepository = UserRepository(database);        // Создаем репозиторий управления пользователями
  final projectRepository = ProjectRepository(database);  // Создаем репозиторий проектов и участников
  final taskRepository = TaskRepository(database);        // Создаем репозиторий задач, истории и комментариев
  final dashboardRepository = DashboardRepository(database); // Создаем репозиторий аналитики на прямых SQL
  final benchmarkRepository = BenchmarkRepository(database); // Создаем репозиторий для стресс-тестов 10k задач

  runApp(                                                // Запуск Flutter: создает корневой виджет и запускает движок
    TaskFlowApp(                                         // Передаем настроенную базу данных и репозитории
      database: database,                                // Экземпляр Drift базы данных
      userRepository: userRepository,                    // Репозиторий пользователей
      projectRepository: projectRepository,              // Репозиторий проектов
      taskRepository: taskRepository,                    // Репозиторий задач
      dashboardRepository: dashboardRepository,          // Репозиторий аналитики
      benchmarkRepository: benchmarkRepository,          // Репозиторий бенчмаркинга
    ),                                                   // Завершение создания TaskFlowApp
  );                                                     // Завершение runApp
}                                                        // Конец функции main

// Корневой виджет приложения TaskFlow
class TaskFlowApp extends StatelessWidget {              // Неизменяемый корневой виджет приложения
  final AppDatabase database;                            // Ссылка на базу данных
  final UserRepository userRepository;                   // Репозиторий пользователей
  final ProjectRepository projectRepository;             // Репозиторий проектов
  final TaskRepository taskRepository;                   // Репозиторий задач
  final DashboardRepository dashboardRepository;         // Репозиторий аналитики
  final BenchmarkRepository benchmarkRepository;         // Репозиторий бенчмарка

  const TaskFlowApp({                                    // Конструктор корневого виджета
    super.key,                                           // Ключ виджета
    required this.database,                              // Обязательная база данных
    required this.userRepository,                        // Обязательный репозиторий пользователей
    required this.projectRepository,                     // Обязательный репозиторий проектов
    required this.taskRepository,                        // Обязательный репозиторий задач
    required this.dashboardRepository,                   // Обязательный репозиторий аналитики
    required this.benchmarkRepository,                   // Обязательный репозиторий бенчмарка
  });                                                    // Завершение конструктора

  @override                                              // Построение дерева виджетов
  Widget build(BuildContext context) {                   // Метод build
    return MultiRepositoryProvider(                      // Внедрение зависимостей репозиториев в контекст дерева
      providers: [                                       // Список предоставляемых репозиториев
        RepositoryProvider.value(value: database),       // Предоставляем базу данных
        RepositoryProvider.value(value: userRepository), // Предоставляем репозиторий пользователей
        RepositoryProvider.value(value: projectRepository), // Предоставляем репозиторий проектов
        RepositoryProvider.value(value: taskRepository), // Предоставляем репозиторий задач
        RepositoryProvider.value(value: dashboardRepository), // Предоставляем аналитику
        RepositoryProvider.value(value: benchmarkRepository), // Предоставляем бенчмарк
      ],                                                 // Завершение списка провайдеров
      child: MultiBlocProvider(                          // Внедрение глобальных BLoC компонентов
        providers: [                                     // Список глобальных BLoC
          BlocProvider(                                  // Провайдер BLoC пользователей
            create: (ctx) => UsersBloc(userRepository: userRepository), // Создание UsersBloc
          ),                                             // Завершение BlocProvider
          BlocProvider(                                  // Провайдер BLoC проектов
            create: (ctx) => ProjectsBloc(projectRepository: projectRepository), // Создание ProjectsBloc
          ),                                             // Завершение BlocProvider
          BlocProvider(                                  // Провайдер BLoC задач
            create: (ctx) => TasksBloc(taskRepository: taskRepository), // Создание TasksBloc
          ),                                             // Завершение BlocProvider
          BlocProvider(                                  // Провайдер BLoC аналитики дашборда
            create: (ctx) => DashboardBloc(dashboardRepository: dashboardRepository), // Создание DashboardBloc
          ),                                             // Завершение BlocProvider
          BlocProvider(                                  // Провайдер BLoC корзины задач
            create: (ctx) => TrashBloc(taskRepository: taskRepository), // Создание TrashBloc
          ),                                             // Завершение BlocProvider
          BlocProvider(                                  // Провайдер BLoC нагрузочного тестирования
            create: (ctx) => BenchmarkBloc(benchmarkRepository: benchmarkRepository), // Создание BenchmarkBloc
          ),                                             // Завершение BlocProvider
        ],                                               // Завершение списка BlocProvider
        child: MaterialApp(                              // Корневое приложение MaterialApp
          title: 'TaskFlow',                             // Наименование приложения
          debugShowCheckedModeBanner: false,             // Отключение баннера debug в правом верхнем углу
          theme: AppTheme.lightTheme,                    // Настроенная тема Material 3
          home: const HomeScreen(),                      // Главный стартовый экран приложения с вкладками
        ),                                               // Завершение MaterialApp
      ),                                                 // Завершение MultiBlocProvider
    );                                                   // Завершение MultiRepositoryProvider
  }                                                      // Завершение build
}                                                        // Конец класса TaskFlowApp
