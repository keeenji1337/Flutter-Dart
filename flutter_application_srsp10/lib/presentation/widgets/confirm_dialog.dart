import 'package:flutter/material.dart';                  // Компоненты Flutter Material

// Универсальный диалог подтверждения опасных операций (удаление, откат и т.д.)
class ConfirmDialog extends StatelessWidget {            // Модальный диалог подтверждения
  final String title;                                    // Заголовок диалогового окна
  final String message;                                  // Поясняющий текст предупреждения
  final String confirmLabel;                             // Текст кнопки подтверждения
  final Color confirmColor;                              // Цвет кнопки подтверждения

  const ConfirmDialog({                                  // Конструктор диалога
    super.key,                                           // Ключ виджета
    required this.title,                                 // Обязательный заголовок
    required this.message,                               // Обязательное сообщение
    this.confirmLabel = 'Подтвердить',                   // Дефолтный текст
    this.confirmColor = Colors.red,                      // Дефолтный красный цвет
  });                                                    // Завершение конструктора

  // Статический вспомогательный метод вызова диалога
  static Future<bool> show(                              // Показывает диалог и возвращает true при подтверждении
    BuildContext context, {                              // Контекст сборки виджетов
    required String title,                               // Заголовок
    required String message,                             // Сообщение
    String confirmLabel = 'Удалить',                     // Текст кнопки
    Color confirmColor = Colors.red,                     // Цвет действия
  }) async {                                             // Асинхронное тело вызова
    final result = await showDialog<bool>(               // Открытие системного диалога
      context: context,                                  // Контекст
      builder: (ctx) => ConfirmDialog(                   // Построение виджета диалога
        title: title,                                    // Заголовок
        message: message,                                // Сообщение
        confirmLabel: confirmLabel,                      // Текст
        confirmColor: confirmColor,                      // Цвет
      ),                                                 // Завершение builder
    );                                                   // Завершение showDialog
    return result ?? false;                              // Возврат true или false
  }                                                      // Завершение show

  @override                                              // Построение верстки диалога
  Widget build(BuildContext context) {                   // Метод build
    return AlertDialog(                                  // Стандартный AlertDialog Material 3
      title: Text(title),                                // Текст заголовка
      content: Text(message),                            // Текст описания действия
      shape: RoundedRectangleBorder(                     // Скругленные углы диалога
        borderRadius: BorderRadius.circular(16),         // Радиус 16dp
      ),                                                 // Завершение формы
      actions: [                                         // Кнопки действий
        TextButton(                                      // Кнопка отмены
          onPressed: () => Navigator.of(context).pop(false), // Закрытие с возвратом false
          child: const Text('Отмена'),                   // Текст отмены
        ),                                               // Завершение TextButton
        ElevatedButton(                                  // Кнопка подтверждения
          style: ElevatedButton.styleFrom(               // Стили кнопки
            backgroundColor: confirmColor,               // Цвет фона
            foregroundColor: Colors.white,               // Белый текст
          ),                                             // Завершение стиля
          onPressed: () => Navigator.of(context).pop(true), // Закрытие с возвратом true
          child: Text(confirmLabel),                     // Текст подтверждения
        ),                                               // Завершение ElevatedButton
      ],                                                 // Завершение actions
    );                                                   // Завершение AlertDialog
  }                                                      // Завершение build
}                                                        // Конец класса ConfirmDialog

