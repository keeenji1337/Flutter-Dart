import 'dart:collection';
import '../models/event.dart';
import '../models/person.dart';
import '../models/registration.dart';
import '../utils/dart_examples.dart';

/// Единое хранилище мероприятий, регистраций, избранного и очереди ожидания.
/// Наглядно демонстрирует структуры данных Dart: List, Set, Map и Queue,
/// а также асинхронную загрузку (Future, async/await, try/catch/finally, then/catchError/whenComplete).
class EventService {
  // 1. List — список всех мероприятий
  final List<Event> _events = [];

  // 2. List — список оформленных регистраций пользователя
  final List<Registration> _registrations = [];

  // 3. Set — идентификаторы избранных мероприятий без повторений
  final Set<String> _favoriteEventIds = <String>{};

  // 4. Map — количество занятых мест (регистраций) для каждого мероприятия (eventId -> count)
  final Map<String, int> _registrationCounts = <String, int>{};

  // 5. Queue — очередь ожидания для каждого мероприятия, если свободных мест больше нет
  final Map<String, Queue<Student>> _waitlists = <String, Queue<Student>>{};

  List<Event> get events => List.unmodifiable(_events);
  List<Registration> get registrations => List.unmodifiable(_registrations);
  Set<String> get favoriteEventIds => Set.unmodifiable(_favoriteEventIds);

  /// Инициализация тестовыми мероприятиями, хранящимися в коде приложения.
  void _seedInitialEvents() {
    if (_events.isNotEmpty) return;

    final Organizer itClubOrg = Organizer(
      name: 'Алексей Соколов',
      email: 'itclub@smolgu.ru',
      department: 'Факультет физико-математических наук',
    );
    final Organizer scienceOrg = Organizer(
      name: 'Мария Иванова',
      email: 'science@smolgu.ru',
      department: 'Студенческое научное общество',
    );
    final Organizer sportOrg = Organizer(
      name: 'Дмитрий Волков',
      email: 'sport@smolgu.ru',
      department: 'Спортивный клуб СмолГУ',
    );
    final Organizer artOrg = Organizer(
      name: 'Елена Петрова',
      email: 'art@smolgu.ru',
      department: 'Творческий центр университета',
    );

    _events.addAll([
      Event(
        id: 'evt_1',
        title: 'Хакатон «Campus Code 2026»',
        description:
            'Командная разработка полезных сервисов для студентов на Flutter и Python за 24 часа.',
        category: 'ИТ',
        date: DateTime(2026, 12, 14, 10, 0),
        location: 'Главный корпус, ауд. 304',
        maxSeats: 25,
        rating: 4.9,
        isOnlineAvailable: true,
        organizer: itClubOrg,
      ),
      Event(
        id: 'evt_2',
        title: 'Научная конференция «Шаг в науку»',
        description:
            'Выступления студентов с докладами, разбор статей и советы по грантам.',
        category: 'Наука',
        date: DateTime(2026, 12, 18, 14, 30),
        location: 'Актовый зал',
        maxSeats: 40,
        rating: 4.7,
        isOnlineAvailable: true,
        organizer: scienceOrg,
      ),
      Event(
        id: 'evt_3',
        title: 'Турнир по настольному теннису',
        description:
            'Университетское первенство среди студентов всех факультетов. Ракетки выдаются на месте.',
        category: 'Спорт',
        date: DateTime(2026, 12, 20, 16, 0),
        location: 'Спортивный зал №2',
        maxSeats: 2, // Мало мест, чтобы удобно проверить работу Queue (очереди ожидания)!
        rating: 4.8,
        isOnlineAvailable: false,
        organizer: sportOrg,
      ),
      Event(
        id: 'evt_4',
        title: 'Мастер-класс по UX/UI дизайну',
        description:
            'Учимся проектировать удобные мобильные интерфейсы и прототипы в Figma.',
        category: 'Творчество',
        date: DateTime(2026, 12, 22, 17, 0),
        location: 'Коворкинг «Точка кипения»',
        maxSeats: 15,
        rating: 4.9,
        isOnlineAvailable: true,
        organizer: artOrg,
      ),
      Event(
        id: 'evt_5',
        title: 'Ярмарка вакансий и стажировок',
        description:
            'Встреча с региональными ИТ-компаниями, разбор резюме и быстрые собеседования.',
        category: 'Карьера',
        date: DateTime(2026, 12, 25, 12, 0),
        location: 'Холл 2 этажа',
        maxSeats: 30,
        rating: 4.6,
        isOnlineAvailable: false,
        organizer: itClubOrg,
      ),
    ]);

    // Начальные счётчики занятых мест в Map (для турнира оставим 2 из 2 мест, чтобы сразу увидеть очередь, или 1 из 2)
    _registrationCounts['evt_1'] = 10;
    _registrationCounts['evt_2'] = 18;
    _registrationCounts['evt_3'] = 2; // Мест нет -> можно встать в Queue!
    _registrationCounts['evt_4'] = 7;
    _registrationCounts['evt_5'] = 12;

    // Демонстрационная очередь ожидания для evt_3
    _waitlists['evt_3'] = Queue<Student>()
      ..add(
        Student(
          name: 'Иван Смирнов',
          email: 'ivan.smirnov@student.smolgu.ru',
          studyProgram: 'Программная инженерия',
          course: 2,
        ),
      );
  }

  /// Асинхронная загрузка списка мероприятий (async / await / try / catch / finally + Future.delayed).
  Future<List<Event>> loadEventsAsync({bool simulateError = false}) async {
    try {
      // Имитация сетевой задержки
      await Future.delayed(const Duration(milliseconds: 900));

      if (simulateError) {
        throw Exception('Не удалось загрузить мероприятия с сервера.');
      }

      _seedInitialEvents();
      return List.unmodifiable(_events);
    } catch (e) {
      rethrow;
    } finally {
      // Блок finally выполняется всегда: и при успехе, и при ошибке
      // Здесь обычно освобождают ресурсы или записывают лог завершения загрузки.
    }
  }

  /// Демонстрация цепочки Future через then(), catchError() и whenComplete().
  Future<String> fetchSummaryWithCallbacks() {
    return Future<String>.delayed(
      const Duration(milliseconds: 500),
      () {
        final int totalFree = getTotalFreeSeats();
        return 'Загружено мероприятий: ${_events.length}, свободно мест: $totalFree';
      },
    ).then((String message) {
      return '✅ $message';
    }).catchError((Object error) {
      return '❌ Ошибка подсчёта сводки: $error';
    }).whenComplete(() {
      // Вызывается в любом случае после завершения Future
    });
  }

  // ==================== ОПЕРАЦИИ СО СТРУКТУРАМИ ДАННЫХ ====================

  /// Количество занятых мест по id мероприятия (чтение из Map).
  int getOccupiedSeats(String eventId) {
    return _registrationCounts[eventId] ?? 0;
  }

  /// Количество свободных мест на мероприятии.
  int getFreeSeats(Event event) {
    final int occupied = getOccupiedSeats(event.id);
    final int free = event.maxSeats - occupied;
    return free > 0 ? free : 0;
  }

  /// Суммарное количество свободных мест по всем мероприятиям с использованием fold().
  int getTotalFreeSeats() {
    return _events.fold<int>(
      0,
      (int sum, Event event) => sum + getFreeSeats(event),
    );
  }

  /// Добавление или удаление из избранного (Set не хранит дубликаты).
  bool toggleFavorite(String eventId) {
    if (_favoriteEventIds.contains(eventId)) {
      _favoriteEventIds.remove(eventId);
      return false;
    } else {
      _favoriteEventIds.add(eventId);
      return true;
    }
  }

  bool isFavorite(String eventId) {
    return _favoriteEventIds.contains(eventId);
  }

  /// Поиск мероприятия по id в List.
  Event? findEventById(String eventId) {
    for (final Event event in _events) {
      if (event.id == eventId) {
        return event;
      }
    }
    return null;
  }

  /// Поиск и фильтрация мероприятий по названию и категории (метод where()).
  List<Event> searchAndFilterEvents({
    required String query,
    required String category,
    bool onlyFavorites = false,
  }) {
    final String normalizedQuery = query.trim().toLowerCase();

    return filterEventsByRule(_events, (Event event) {
      final bool matchesQuery = normalizedQuery.isEmpty ||
          event.title.toLowerCase().contains(normalizedQuery) ||
          event.description.toLowerCase().contains(normalizedQuery);
      final bool matchesCategory =
          category == 'Все' || event.category == category;
      final bool matchesFavorite =
          !onlyFavorites || _favoriteEventIds.contains(event.id);

      return matchesQuery && matchesCategory && matchesFavorite;
    });
  }

  /// Сортировка переданного списка мероприятий: по дате или по свободным местам.
  List<Event> sortEvents(List<Event> list, {required bool byFreeSeats}) {
    final List<Event> copy = List<Event>.from(list);
    if (byFreeSeats) {
      copy.sort((Event a, Event b) => getFreeSeats(b).compareTo(getFreeSeats(a)));
    } else {
      copy.sort((Event a, Event b) => a.date.compareTo(b.date));
    }
    return copy;
  }

  /// Проверка, зарегистрирован ли уже пользователь на данное мероприятие.
  bool isRegisteredForEvent(String eventId) {
    return _registrations.any((Registration r) => r.event.id == eventId);
  }

  /// Добавление новой регистрации в List и обновление счётчика в Map.
  void addRegistration(Registration registration) {
    _registrations.add(registration);
    final String eventId = registration.event.id;
    _registrationCounts[eventId] = getOccupiedSeats(eventId) + 1;
    registration.event.logAction(
      'Зарегистрирован студент ${registration.student.name}',
    );
  }

  /// Отмена регистрации: удаление из List, уменьшение счётчика в Map
  /// и автоматическое продвижение первого студента из очереди ожидания Queue!
  String cancelRegistration(String registrationId) {
    final int index =
        _registrations.indexWhere((Registration r) => r.id == registrationId);
    if (index == -1) {
      return 'Регистрация не найдена.';
    }

    final Registration removed = _registrations.removeAt(index);
    final String eventId = removed.event.id;
    final int currentCount = getOccupiedSeats(eventId);
    if (currentCount > 0) {
      _registrationCounts[eventId] = currentCount - 1;
    }

    // Если в очереди ожидания Queue есть студенты — переводим первого из очереди!
    final Queue<Student>? queue = _waitlists[eventId];
    if (queue != null && queue.isNotEmpty && getFreeSeats(removed.event) > 0) {
      final Student nextStudent = queue.removeFirst();
      _registrationCounts[eventId] = getOccupiedSeats(eventId) + 1;
      return 'Запись отменена. Место передано из очереди ожидания: ${nextStudent.name}.';
    }

    return 'Регистрация на «${removed.event.title}» отменена.';
  }

  // ==================== РАБОТА С ОЧЕРЕДЬЮ ОЖИДАНИЯ (QUEUE) ====================

  List<Student> getWaitlist(String eventId) {
    final Queue<Student>? queue = _waitlists[eventId];
    return queue == null ? [] : queue.toList();
  }

  bool isInWaitlist(String eventId, String studentEmail) {
    final Queue<Student>? queue = _waitlists[eventId];
    if (queue == null) return false;
    return queue.any(
      (Student s) => s.email.toLowerCase() == studentEmail.toLowerCase(),
    );
  }

  void joinWaitlist(String eventId, Student student) {
    _waitlists.putIfAbsent(eventId, () => Queue<Student>());
    if (!isInWaitlist(eventId, student.email)) {
      _waitlists[eventId]!.addLast(student);
    }
  }

  void leaveWaitlist(String eventId, String studentEmail) {
    final Queue<Student>? queue = _waitlists[eventId];
    if (queue == null) return;
    queue.removeWhere(
      (Student s) => s.email.toLowerCase() == studentEmail.toLowerCase(),
    );
  }
}
