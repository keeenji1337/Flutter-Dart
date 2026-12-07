import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/event.dart';
import '../models/registration.dart';
import '../services/event_service.dart';

/// Страница «Мои мероприятия»:
/// показывает активные регистрации и позволяет отменить любую из них.
class MyEventsPage extends StatefulWidget {
  final EventService eventService;
  final VoidCallback onDataChanged;

  const MyEventsPage({
    super.key,
    required this.eventService,
    required this.onDataChanged,
  });

  @override
  State<MyEventsPage> createState() => _MyEventsPageState();
}

class _MyEventsPageState extends State<MyEventsPage> {
  Future<void> _confirmCancel(Registration registration) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Отмена регистрации'),
          content: Text(
            'Вы действительно хотите отменить запись на «${registration.event.title}»?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Оставить'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Отменить запись'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      final String message =
          widget.eventService.cancelRegistration(registration.id);
      widget.onDataChanged();
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Registration> registrations = widget.eventService.registrations;
    final String userEmail =
        FirebaseAuth.instance.currentUser?.email ?? 'student@smolgu.ru';

    // Находим мероприятия, где текущий пользователь стоит в очереди ожидания
    final List<Event> waitlistedEvents = widget.eventService.events
        .where((Event e) => widget.eventService.isInWaitlist(e.id, userEmail))
        .toList();

    if (registrations.isEmpty && waitlistedEvents.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_note, size: 64, color: Colors.grey),
              SizedBox(height: 12),
              Text(
                'Вы пока не зарегистрированы ни на одно мероприятие.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (registrations.isNotEmpty) ...[
          const Text(
            'Мои записи',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...registrations.map((Registration reg) {
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reg.event.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Дата: ${reg.event.formattedDate}'),
                    Text('Формат: ${reg.participationFormat}'),
                    Text('Направление: ${reg.student.studyProgram}'),
                    Text('Возраст: ${reg.age}'),
                    Text('Предпочтения: ${reg.preferences}'),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade600,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _confirmCancel(reg),
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text('Отменить регистрацию'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        if (waitlistedEvents.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Очередь ожидания (Queue)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...waitlistedEvents.map((Event event) {
            return Card(
              color: Colors.orange.shade50,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(event.title),
                subtitle: Text('Ожидаете место • ${event.formattedDate}'),
                trailing: IconButton(
                  icon: const Icon(Icons.close, color: Colors.orange),
                  onPressed: () {
                    setState(() {
                      widget.eventService.leaveWaitlist(event.id, userEmail);
                    });
                  },
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}
