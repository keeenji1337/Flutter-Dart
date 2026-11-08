import 'dart:io';                                         // Работа с файловой системой локального устройства
import 'package:drift/drift.dart';                           // Библиотека Drift: компоненты создания базы данных
import 'package:drift/native.dart';                          // Нативный драйвер SQLite (NativeDatabase)
import 'package:path/path.dart' as p;                       // Утилиты конкатенации файловых путей
import 'package:path_provider/path_provider.dart';          // Получение системных каталогов Android / iOS / Desktop

// Создает ленивое подключение к SQLite базе данных приложения TaskFlow
LazyDatabase openConnection() {                          // Возвращает объект отложенного подключения
  return LazyDatabase(() async {                         // Асинхронная инициализация при первом обращении
    final dbFolder = await getApplicationDocumentsDirectory(); // Получаем каталог документов текущего приложения
    final file = File(p.join(dbFolder.path, 'taskflow.sqlite')); // Формируем абсолютный путь к файлу БД
    return NativeDatabase.createInBackground(file);      // Открываем базу в фоновом изоляте для высокой плавности UI
  });                                                    // Завершение лямбды
}                                                        // Завершение функции openConnection

