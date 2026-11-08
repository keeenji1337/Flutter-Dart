import 'package:flutter/material.dart';                  // Базовые компоненты Flutter Material
import 'package:flutter_bloc/flutter_bloc.dart';            // Управление состоянием BLoC
import '../../bloc/benchmark/benchmark_bloc.dart';        // BLoC бенчмарка
import '../../bloc/benchmark/benchmark_event.dart';       // События бенчмарка
import '../../bloc/benchmark/benchmark_state.dart';       // Состояния бенчмарка

// Экран нагрузочного тестирования: генерация 10k задач и замер скорости SQLite с/без индексов (п. 4.4)
class BenchmarkScreen extends StatelessWidget {          // Виджет экрана бенчмаркинга
  const BenchmarkScreen({super.key});                    // Конструктор

  @override                                              // Построение экрана
  Widget build(BuildContext context) {                   // Метод build
    return Scaffold(                                     // Основной контейнер экрана
      appBar: AppBar(                                    // Верхняя панель
        title: const Text('Производительность (10k)'),   // Заголовок
      ),                                                 // Завершение AppBar
      body: BlocConsumer<BenchmarkBloc, BenchmarkState>( // Слушатель и строитель бенчмарка
        listener: (context, state) {                     // Обработчик ошибок
          if (state.errorMessage != null) {              // Ошибка
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.errorMessage!), backgroundColor: Colors.red)); // Снекбар
          }                                              // Конец if
        },                                               // Завершение listener
        builder: (context, state) {                      // Построитель UI
          final isBusy = state.isSeeding || state.isRunningBenchmark; // Флаг занятости
          final r = state.result;                        // Результаты замеров

          return ListView(                               // Скроллируемый список экрана
            padding: const EdgeInsets.all(16),           // Отступы 16dp
            children: [                                  // Секции экрана
              // Информационный блок задания 4.4
              Card(                                      // Карточка условий задания
                color: Colors.blue.shade50,              // Светло-синий фон
                child: const Padding(                    // Отступы
                  padding: EdgeInsets.all(16),           // 16dp
                  child: Column(                         // Колонка описания
                    crossAxisAlignment: CrossAxisAlignment.start, // Влево
                    children: [                          // Элементы
                      Text('Требование 4.4. Производительность', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueAccent)), // Заголовок
                      SizedBox(height: 6),               // Отступ
                      Text('• Создание тестовой базы данных: 1 000 пользователей, 100 проектов, 10 000 задач в SQLite.\n• Сравнение скорости фильтрации и сортировки с использованием B-Tree индексов и без них (Full Scan).\n• Демонстрация пагинации больших объемов данных.'), // Описание
                    ],                                   // Завершение children
                  ),                                     // Завершение Padding
                ),                                       // Завершение Card
              ),                                         // Завершение Card

              const SizedBox(height: 16),                // Отступ 16dp

              // Блок генерации тестового набора данных
              Card(                                      // Карточка генерации данных
                child: Padding(                          // Отступы
                  padding: const EdgeInsets.all(16),     // 16dp
                  child: Column(                         // Колонка управления
                    crossAxisAlignment: CrossAxisAlignment.start, // Влево
                    children: [                          // Элементы
                      const Text('1. Генерация тестовых данных', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), // Заголовок
                      const SizedBox(height: 6),         // Отступ
                      const Text('Создает 1 000 пользователей, 100 проектов и 10 000 задач с помощью пакетов Drift Batch.'), // Описание
                      const SizedBox(height: 12),        // Отступ
                      if (state.isSeeding) ...[          // Если идет генерация
                        LinearProgressIndicator(value: state.progress), // Индикатор прогресса
                        const SizedBox(height: 8),       // Отступ
                        Text(state.statusMessage, style: const TextStyle(fontSize: 12, color: Colors.blue)), // Сообщение
                        const SizedBox(height: 12),      // Отступ
                      ],                                 // Завершение if
                      SizedBox(                          // Кнопка на всю ширину
                        width: double.infinity,          // Ширина
                        child: ElevatedButton.icon(      // Кнопка запуска генерации
                          icon: const Icon(Icons.cloud_upload_outlined), // Иконка
                          label: const Text('Сгенерировать 10 000 задач'), // Текст
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white), // Стиль
                          onPressed: isBusy              // Блокировка если занят
                              ? null                     // Отключено
                              : () => context.read<BenchmarkBloc>().add(const SeedBenchmarkDatasetEvent()), // Запуск в BLoC
                        ),                               // Завершение ElevatedButton
                      ),                                 // Завершение SizedBox
                    ],                                   // Завершение children Column
                  ),                                     // Завершение Padding
                ),                                       // Завершение Card
              ),                                         // Завершение Card

              const SizedBox(height: 16),                // Отступ 16dp

              // Блок сравнительного тестирования индексов
              Card(                                      // Карточка бенчмарка
                child: Padding(                          // Отступы
                  padding: const EdgeInsets.all(16),     // 16dp
                  child: Column(                         // Колонка теста
                    crossAxisAlignment: CrossAxisAlignment.start, // Влево
                    children: [                          // Элементы
                      const Text('2. Сравнительный бенчмарк индексов', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), // Заголовок
                      const SizedBox(height: 6),         // Отступ
                      const Text('Выполняет одинаковые запросы выборки и сортировки: сначала с B-Tree индексами, затем после удаления индексов (DROP INDEX).'), // Описание
                      const SizedBox(height: 12),        // Отступ
                      if (state.isRunningBenchmark) ...[ // Если идет тест
                        const LinearProgressIndicator(), // Бегущая полоса
                        const SizedBox(height: 8),       // Отступ
                        Text(state.statusMessage, style: const TextStyle(fontSize: 12, color: Colors.orange)), // Статус
                        const SizedBox(height: 12),      // Отступ
                      ],                                 // Завершение if
                      SizedBox(                          // Кнопка замера
                        width: double.infinity,          // Ширина
                        child: ElevatedButton.icon(      // Кнопка
                          icon: const Icon(Icons.speed), // Иконка спидометра
                          label: const Text('Запустить сравнение производительности'), // Текст
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white), // Стиль
                          onPressed: isBusy              // Блокировка
                              ? null                     // Отключено
                              : () => context.read<BenchmarkBloc>().add(const RunBenchmarkComparisonEvent()), // Запуск в BLoC
                        ),                               // Завершение ElevatedButton
                      ),                                 // Завершение SizedBox
                    ],                                   // Завершение children Column
                  ),                                     // Завершение Padding
                ),                                       // Завершение Card
              ),                                         // Завершение Card

              const SizedBox(height: 16),                // Отступ 16dp

              // Блок результатов тестирования
              if (r != null) ...[                        // Если замеры выполнены
                Card(                                    // Карточка результатов
                  color: Colors.green.shade50,           // Светло-зеленый фон
                  child: Padding(                        // Отступы
                    padding: const EdgeInsets.all(16),   // 16dp
                    child: Column(                       // Колонка метрик
                      crossAxisAlignment: CrossAxisAlignment.start, // Влево
                      children: [                        // Элементы
                        const Text('Результаты нагрузочного теста:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)), // Заголовок
                        const SizedBox(height: 8),       // Отступ
                        Text('База данных содержит: ${r.totalTasksCount} задач, ${r.totalProjectsCount} проектов, ${r.totalUsersCount} пользователей.', style: const TextStyle(fontWeight: FontWeight.w600)), // Числа
                        const Divider(height: 20),       // Разделитель

                        // Сравнение 1: Поиск и фильтрация
                        const Text('1. Фильтрация и поиск (project, status, priority):', style: TextStyle(fontWeight: FontWeight.bold)), // Заголовок 1
                        const SizedBox(height: 4),       // Отступ
                        Row(                             // Сравнение времени
                          mainAxisAlignment: MainAxisAlignment.spaceBetween, // По краям
                          children: [                    // Числа
                            Text('С индексами: ${r.searchWithIndexMs} мс', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)), // С индексом
                            Text('Без индексов: ${r.searchWithoutIndexMs} мс', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)), // Без индекса
                          ],                             // Завершение children
                        ),                               // Завершение Row
                        Text('Ускорение благодаря B-Tree индексам: в ${(r.searchWithoutIndexMs / (r.searchWithIndexMs == 0 ? 1 : r.searchWithIndexMs)).toStringAsFixed(1)} раз!'), // Анализ

                        const Divider(height: 20),       // Разделитель

                        // Сравнение 2: Сортировка по дедлайну и пагинация
                        const Text('2. Сортировка по дедлайну (ORDER BY deadline):', style: TextStyle(fontWeight: FontWeight.bold)), // Заголовок 2
                        const SizedBox(height: 4),       // Отступ
                        Row(                             // Сравнение времени
                          mainAxisAlignment: MainAxisAlignment.spaceBetween, // По краям
                          children: [                    // Числа
                            Text('С индексами: ${r.sortWithIndexMs} мс', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)), // С индексом
                            Text('Без индексов: ${r.sortWithoutIndexMs} мс', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)), // Без индекса
                          ],                             // Завершение children
                        ),                               // Завершение Row
                        Text('Ускорение благодаря B-Tree индексам: в ${(r.sortWithoutIndexMs / (r.sortWithIndexMs == 0 ? 1 : r.sortWithIndexMs)).toStringAsFixed(1)} раз!'), // Анализ
                      ],                                 // Завершение children Column
                    ),                                   // Завершение Padding
                  ),                                     // Завершение Card
                ),                                       // Завершение Card
              ],                                         // Завершение if r != null
            ],                                           // Завершение children ListView
          );                                             // Завершение ListView
        },                                               // Завершение builder
      ),                                                 // Завершение BlocConsumer
    );                                                   // Завершение Scaffold
  }                                                      // Завершение build
}                                                        // Конец класса BenchmarkScreen

