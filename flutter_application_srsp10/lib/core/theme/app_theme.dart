import 'package:flutter/material.dart';                  // Библиотека компонентов Flutter Material Design 3

// Конфигурация визуального оформления и цветовой палитры приложения TaskFlow
class AppTheme {                                         // Класс централизованной настройки тем интерфейса
  static const primaryColor = Color(0xFF1E88E5);         // Основной синий акцентный цвет (Material Blue 600)
  static const secondaryColor = Color(0xFF26A69A);       // Вторичный бирюзовый цвет (Teal 400)
  static const backgroundColor = Color(0xFFF8F9FA);     // Светло-серый нейтральный фон для комфорта глаз
  static const surfaceColor = Colors.white;              // Чистый белый цвет поверхностей карточек
  static const errorColor = Color(0xFFE53935);           // Сигнальный красный цвет ошибок и предупреждений

  // Цвета для статусов задач
  static const statusTodoColor = Color(0xFF546E7A);      // Серо-голубой цвет для статуса "Ожидает"
  static const statusInProgressColor = Color(0xFFFB8C00);// Насыщенный оранжевый для "В работе"
  static const statusDoneColor = Color(0xFF43A047);      // Зеленый для "Завершена"
  static const statusCancelledColor = Color(0xFF757575); // Нейтральный серый для "Отменена"

  // Цвета для приоритетов задач
  static const priorityLowColor = Color(0xFF2E7D32);     // Спокойный зеленый для низкого приоритета
  static const priorityMediumColor = Color(0xFF0288D1);  // Голубой для среднего приоритета
  static const priorityHighColor = Color(0xFFF57C00);    // Оранжевый для высокого приоритета
  static const priorityCriticalColor = Color(0xFFD32F2F);// Ярко-красный для критического приоритета

  // Определение светлой темы Material Design 3
  static ThemeData get lightTheme {                      // Геттер светлой темы приложения
    return ThemeData(                                    // Экземпляр ThemeData
      useMaterial3: true,                                // Активация стандарта Material 3
      colorScheme: ColorScheme.fromSeed(                 // Генерация гармоничной схемы на основе сид-цвета
        seedColor: primaryColor,                         // Основной сид
        primary: primaryColor,                           // Основной цвет
        secondary: secondaryColor,                       // Вторичный акцент
        surface: surfaceColor,                           // Поверхности
        error: errorColor,                               // Ошибки
      ),                                                 // Завершение ColorScheme
      scaffoldBackgroundColor: backgroundColor,          // Фоновый цвет экранов Scaffold
      appBarTheme: const AppBarTheme(                    // Оформление верхней панели AppBar
        centerTitle: false,                              // Заголовок выровнен по левому краю
        elevation: 0,                                    // Без тени для современного плоского вида
        backgroundColor: surfaceColor,                   // Белый фон панели
        foregroundColor: Color(0xFF212121),              // Темный цвет текста и иконок
        iconTheme: IconThemeData(color: primaryColor),   // Синий цвет иконок
      ),                                                 // Завершение AppBarTheme
      cardTheme: CardThemeData(                          // Настройка карточек Card
        elevation: 1,                                    // Легкая мягкая тень
        color: surfaceColor,                             // Белый фон
        shape: RoundedRectangleBorder(                   // Скругленные углы карточек
          borderRadius: BorderRadius.circular(12),       // Радиус скругления 12dp
        ),                                               // Завершение формы
        margin: const EdgeInsets.symmetric(              // Внешние отступы карточек
          horizontal: 16,                                // Горизонтальный отступ 16dp
          vertical: 6,                                   // Вертикальный отступ 6dp
        ),                                               // Завершение margin
      ),                                                 // Завершение CardThemeData
      inputDecorationTheme: InputDecorationTheme(        // Оформление полей ввода TextField
        filled: true,                                    // Заливка фона поля
        fillColor: Colors.white,                         // Белый фон поля ввода
        border: OutlineInputBorder(                      // Базовая рамка
          borderRadius: BorderRadius.circular(10),       // Радиус скругления рамки
          borderSide: const BorderSide(color: Color(0xFFCFD8DC)), // Нейтральный цвет рамки
        ),                                               // Завершение рамки
        enabledBorder: OutlineInputBorder(               // Рамка в неактивном состоянии
          borderRadius: BorderRadius.circular(10),       // Скругление
          borderSide: const BorderSide(color: Color(0xFFCFD8DC)), // Цвет
        ),                                               // Завершение enabledBorder
        focusedBorder: OutlineInputBorder(               // Рамка в фокусе
          borderRadius: BorderRadius.circular(10),       // Скругление
          borderSide: const BorderSide(color: primaryColor, width: 2), // Акцентная рамка
        ),                                               // Завершение focusedBorder
        contentPadding: const EdgeInsets.symmetric(      // Внутренние отступы текста
          horizontal: 16,                                // Отступ по горизонтали
          vertical: 14,                                  // Отступ по вертикали
        ),                                               // Завершение contentPadding
      ),                                                 // Завершение InputDecorationTheme
      navigationBarTheme: const NavigationBarThemeData(  // Стиль нижней навигации Material 3
        labelTextStyle: WidgetStatePropertyAll(          // Настройка подписей вкладок
          TextStyle(fontSize: 11, fontWeight: FontWeight.w600), // Компактный шрифт без переносов
        ),                                               // Завершение WidgetStatePropertyAll
      ),                                                 // Завершение NavigationBarThemeData
    );                                                   // Завершение ThemeData
  }                                                      // Завершение lightTheme
}                                                        // Конец класса AppTheme

