import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/person.dart';
import '../services/auth_service.dart';
import '../services/event_service.dart';
import '../utils/dart_examples.dart';
import 'about_page.dart';

/// Страница профиля пользователя:
/// отображает данные из Firebase Authentication, статистику по структурам данных,
/// переход на экран «О приложении», интерактивную проверку тем Dart и кнопку выхода.
class ProfilePage extends StatelessWidget {
  final AuthService authService;
  final EventService eventService;

  const ProfilePage({
    super.key,
    required this.authService,
    required this.eventService,
  });

  Future<void> _showDartDemoDialog(BuildContext context) async {
    final String variablesInfo = runVariablesDemo();
    final Map<String, dynamic> functionalInfo = runFunctionalListExample();
    final String summaryWithThen =
        await eventService.fetchSummaryWithCallbacks();
    final List<String> eventLoopSteps = await runEventLoopDemo();

    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Демонстрация тем Dart'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Переменные и типы:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(variablesInfo),
                const SizedBox(height: 10),
                const Text(
                  'Вспомогательные функции:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('• isPrime(17) = ${isPrime(17)}'),
                Text('• factorial(5) = ${factorial(5)}'),
                Text('• findMax([4, 19, 7, 12]) = ${findMax([4, 19, 7, 12])}'),
                Text('• isLeapYear(2024) = ${isLeapYear(2024)}'),
                const SizedBox(height: 10),
                const Text(
                  'where(), map(), fold():',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('Исходные залы: ${functionalInfo['source']}'),
                Text('Крупные залы (>=10): ${functionalInfo['roomLabels']}'),
                Text('Всего мест (fold): ${functionalInfo['totalSeats']}'),
                const SizedBox(height: 10),
                const Text(
                  'Future + then/catchError/whenComplete:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(summaryWithThen),
                const SizedBox(height: 10),
                const Text(
                  'EventLoop (Microtask Queue vs Event Queue):',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                ...eventLoopSteps.map((String step) => Text(step)),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Закрыть'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? firebaseUser = authService.currentUser;
    final String displayName = (firebaseUser?.displayName != null &&
            firebaseUser!.displayName!.trim().isNotEmpty)
        ? firebaseUser.displayName!
        : 'Студент';
    final String email = firebaseUser?.email ?? 'Нет email';

    // Создаём объект класса Student (ООП + Mixin + @override)
    final Student student = Student(
      name: displayName,
      email: email,
      studyProgram: 'Прикладная информатика',
      course: 3,
    )..logAction('Открыт экран профиля');

    // Пример использования map() — получаем названия мероприятий, на которые записан студент
    final List<String> registeredTitles = eventService.registrations
        .map((r) => r.event.title)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.indigo,
                  child: Icon(Icons.person, size: 46, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  student.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  student.email,
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 8),
                Text(
                  buildWelcomeMessage(studentName: student.name),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  student.getRoleDescription(),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.indigo.shade700, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Статистика активности',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'В избранном (Set): ${eventService.favoriteEventIds.length}',
                ),
                Text(
                  'Моих регистраций (List): ${eventService.registrations.length}',
                ),
                Text(
                  'Всего свободных мест в кампусе (fold): ${eventService.getTotalFreeSeats()}',
                ),
                if (registeredTitles.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('Записи: ${registeredTitles.join(', ')}'),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: () => _showDartDemoDialog(context),
          icon: const Icon(Icons.code),
          label: const Text('Показать примеры Dart и EventLoop'),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutPage()),
            );
          },
          icon: const Icon(Icons.info_outline),
          label: const Text('О приложении'),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade600,
            foregroundColor: Colors.white,
          ),
          onPressed: () async {
            await authService.signOut();
          },
          icon: const Icon(Icons.logout),
          label: const Text('Выйти из аккаунта'),
        ),
      ],
    );
  }
}
