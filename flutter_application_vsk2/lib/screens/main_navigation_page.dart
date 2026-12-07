import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/event_service.dart';
import 'about_page.dart';
import 'home_page.dart';
import 'my_events_page.dart';
import 'profile_page.dart';

/// Основной каркас приложения с нижней панелью навигации.
class MainNavigationPage extends StatefulWidget {
  final AuthService authService;
  final EventService eventService;

  const MainNavigationPage({
    super.key,
    required this.authService,
    required this.eventService,
  });

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _selectedIndex = 0;

  final List<String> _titles = const [
    'Campus Events',
    'Мои мероприятия',
    'Профиль',
  ];

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomePage(
        eventService: widget.eventService,
        onDataChanged: () => setState(() {}),
      ),
      MyEventsPage(
        eventService: widget.eventService,
        onDataChanged: () => setState(() {}),
      ),
      ProfilePage(
        authService: widget.authService,
        eventService: widget.eventService,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [
          IconButton(
            tooltip: 'О приложении',
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutPage()),
              );
            },
          ),
        ],
      ),
      body: pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (int index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.event),
            label: 'Мероприятия',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: widget.eventService.registrations.isNotEmpty,
              label: Text('${widget.eventService.registrations.length}'),
              child: const Icon(Icons.bookmark_added_outlined),
            ),
            label: 'Мои записи',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Профиль',
          ),
        ],
      ),
    );
  }
}
