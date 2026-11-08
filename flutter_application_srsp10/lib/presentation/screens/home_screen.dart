import 'package:flutter/material.dart';                  // Базовые UI-компоненты Flutter Material
import 'benchmark_screen.dart';                          // Экран нагрузочного тестирования производительности
import 'dashboard_screen.dart';                          // Экран панели аналитики и статистики
import 'projects_screen.dart';                           // Экран каталога проектов
import 'tasks_screen.dart';                              // Экран каталога задач
import 'trash_screen.dart';                              // Экран корзины (Soft Delete)
import 'users_screen.dart';                              // Экран управления пользователями

// Главный контейнер приложения TaskFlow с нижней навигационной панелью Material 3
class HomeScreen extends StatefulWidget {                 // Главный экран с вкладками
  const HomeScreen({super.key});                         // Конструктор

  @override                                              // Создание состояния
  State<HomeScreen> createState() => _HomeScreenState(); // Привязка State
}                                                        // Конец HomeScreen

class _HomeScreenState extends State<HomeScreen> {       // Класс состояния навигации
  int _currentIndex = 0;                                 // Индекс активной вкладки (по умолчанию Задачи)

  // Список корневых экранов приложения
  final List<Widget> _screens = const [                  // Список экранов
    TasksScreen(),                                       // 0: Задачи
    ProjectsScreen(),                                    // 1: Проекты
    DashboardScreen(),                                   // 2: Панель статистики
    UsersScreen(),                                       // 3: Пользователи
    TrashScreen(),                                       // 4: Корзина
    BenchmarkScreen(),                                   // 5: Нагрузочный бенчмарк 10k
  ];                                                     // Завершение списка экранов

  @override                                              // Построение корневого контейнера
  Widget build(BuildContext context) {                   // Метод build
    return Scaffold(                                     // Scaffold с нижней навигацией
      body: IndexedStack(                                // Сохраняет состояние экранов при переключении
        index: _currentIndex,                            // Индекс отображаемого экрана
        children: _screens,                              // Все экраны
      ),                                                 // Завершение IndexedStack
      bottomNavigationBar: NavigationBar(                // Современная панель NavigationBar Material 3
        selectedIndex: _currentIndex,                    // Активный индекс
        onDestinationSelected: (idx) {                   // Обработка переключения вкладок
          setState(() => _currentIndex = idx);           // Обновление состояния индекса
        },                                               // Завершение onDestinationSelected
        destinations: const [                            // Список назначений навигации
          NavigationDestination(                         // Вкладка задач
            icon: Icon(Icons.task_alt_outlined),         // Иконка в неактивном состоянии
            selectedIcon: Icon(Icons.task_alt),          // Иконка в выбранном состоянии
            label: 'Задачи',                             // Подпись вкладки
          ),                                             // Завершение NavigationDestination
          NavigationDestination(                         // Вкладка проектов
            icon: Icon(Icons.folder_outlined),           // Иконка
            selectedIcon: Icon(Icons.folder),            // Выбранная иконка
            label: 'Проекты',                            // Подпись
          ),                                             // Завершение NavigationDestination
          NavigationDestination(                         // Вкладка аналитики
            icon: Icon(Icons.bar_chart_outlined),        // Иконка
            selectedIcon: Icon(Icons.bar_chart),         // Выбранная
            label: 'Дашборд',                            // Компактная подпись без переноса
          ),                                             // Завершение NavigationDestination
          NavigationDestination(                         // Вкладка пользователей
            icon: Icon(Icons.people_outline),            // Иконка
            selectedIcon: Icon(Icons.people),            // Выбранная
            label: 'Команда',                            // Компактная подпись без переноса
          ),                                             // Завершение NavigationDestination
          NavigationDestination(                         // Вкладка корзины
            icon: Icon(Icons.delete_outline),            // Иконка
            selectedIcon: Icon(Icons.delete),            // Выбранная
            label: 'Корзина',                            // Подпись
          ),                                             // Завершение NavigationDestination
          NavigationDestination(                         // Вкладка бенчмарка
            icon: Icon(Icons.speed_outlined),            // Иконка
            selectedIcon: Icon(Icons.speed),             // Выбранная
            label: 'Тест 10k',                           // Подпись
          ),                                             // Завершение NavigationDestination
        ],                                               // Завершение destinations
      ),                                                 // Завершение bottomNavigationBar
    );                                                   // Завершение Scaffold
  }                                                      // Завершение build
}                                                        // Конец класса _HomeScreenState

