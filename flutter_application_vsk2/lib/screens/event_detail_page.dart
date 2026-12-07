import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/event.dart';
import '../models/person.dart';
import '../services/event_service.dart';
import '../utils/dart_examples.dart';
import 'event_registration_page.dart';

/// Страница подробной информации о выбранном мероприятии.
class EventDetailPage extends StatefulWidget {
  final Event event;
  final EventService eventService;

  const EventDetailPage({
    super.key,
    required this.event,
    required this.eventService,
  });

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  Student _currentStudentFromAuth() {
    final User? user = FirebaseAuth.instance.currentUser;
    final String name = (user?.displayName != null &&
            user!.displayName!.trim().isNotEmpty)
        ? user.displayName!
        : 'Студент СмолГУ';
    final String email = user?.email ?? 'student@smolgu.ru';
    return Student(name: name, email: email);
  }

  @override
  Widget build(BuildContext context) {
    final Event event = widget.event;
    final int freeSeats = widget.eventService.getFreeSeats(event);
    final bool isRegistered = widget.eventService.isRegisteredForEvent(event.id);
    final bool isFav = widget.eventService.isFavorite(event.id);
    final Student student = _currentStudentFromAuth();
    final List<Student> waitlist = widget.eventService.getWaitlist(event.id);
    final bool inWaitlist =
        widget.eventService.isInWaitlist(event.id, student.email);

    return Scaffold(
      appBar: AppBar(
        title: Text(event.title),
        actions: [
          IconButton(
            icon: Icon(isFav ? Icons.favorite : Icons.favorite_border),
            onPressed: () {
              setState(() {
                widget.eventService.toggleFavorite(event.id);
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatEventHeader(event.title),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.category,
                      text: 'Категория: ${event.category}',
                    ),
                    _InfoRow(
                      icon: Icons.calendar_today,
                      text: 'Дата и время: ${event.formattedDate}',
                    ),
                    _InfoRow(
                      icon: Icons.location_on_outlined,
                      text: 'Место: ${event.location}',
                    ),
                    _InfoRow(
                      icon: Icons.star_outline,
                      text: 'Рейтинг: ${event.rating.toStringAsFixed(1)} / 5.0',
                    ),
                    _InfoRow(
                      icon: Icons.person_outline,
                      text: event.organizer.getRoleDescription(),
                    ),
                    _InfoRow(
                      icon: Icons.laptop_chromebook,
                      text: event.isOnlineAvailable
                          ? 'Доступен онлайн-формат'
                          : 'Только очное участие',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: freeSeats > 0
                    ? Colors.green.shade50
                    : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: freeSeats > 0
                      ? Colors.green.shade300
                      : Colors.orange.shade300,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    freeSeats > 0 ? Icons.event_available : Icons.hourglass_top,
                    color: freeSeats > 0
                        ? Colors.green.shade700
                        : Colors.orange.shade800,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      freeSeats > 0
                          ? 'Свободных мест: $freeSeats из ${event.maxSeats}'
                          : 'Свободных мест больше нет (0 из ${event.maxSeats}). '
                              'В очереди ожидания: ${waitlist.length}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Описание мероприятия',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              event.description,
              style: const TextStyle(fontSize: 15, height: 1.45),
            ),
            if (waitlist.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'Очередь ожидания (Queue)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              ...waitlist.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('${entry.key + 1}. ${entry.value.name}'),
                );
              }),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: isRegistered
                  ? const ElevatedButton(
                      onPressed: null,
                      child: Text('Вы уже зарегистрированы'),
                    )
                  : freeSeats > 0
                      ? ElevatedButton.icon(
                          onPressed: () async {
                            final bool? registered = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EventRegistrationPage(
                                  event: event,
                                  eventService: widget.eventService,
                                ),
                              ),
                            );
                            if (registered == true && mounted) {
                              setState(() {});
                            }
                          },
                          icon: const Icon(Icons.how_to_reg),
                          label: const Text('Зарегистрироваться'),
                        )
                      : ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              if (inWaitlist) {
                                widget.eventService.leaveWaitlist(
                                  event.id,
                                  student.email,
                                );
                              } else {
                                widget.eventService.joinWaitlist(
                                  event.id,
                                  student,
                                );
                              }
                            });
                          },
                          icon: Icon(
                            inWaitlist ? Icons.exit_to_app : Icons.queue,
                          ),
                          label: Text(
                            inWaitlist
                                ? 'Выйти из очереди ожидания'
                                : 'Встать в очередь ожидания',
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.indigo),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
