import 'package:flutter/material.dart';
import '../models/event.dart';
import '../services/event_service.dart';
import 'event_detail_page.dart';

/// Главная страница: список мероприятий, поиск, фильтрация, сортировка и избранное.
class HomePage extends StatefulWidget {
  final EventService eventService;
  final VoidCallback onDataChanged;

  const HomePage({
    super.key,
    required this.eventService,
    required this.onDataChanged,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();

  final List<String> _categories = const [
    'Все',
    'ИТ',
    'Наука',
    'Спорт',
    'Творчество',
    'Карьера',
  ];

  String _selectedCategory = 'Все';
  bool _onlyFavorites = false;
  bool _sortByFreeSeats = false;
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Асинхронная загрузка мероприятий с индикатором загрузки и try / catch / finally.
  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      await widget.eventService.loadEventsAsync();
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Загружаем мероприятия кампуса...'),
          ],
        ),
      );
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadEvents,
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }

    final List<Event> filtered = widget.eventService.searchAndFilterEvents(
      query: _searchController.text,
      category: _selectedCategory,
      onlyFavorites: _onlyFavorites,
    );
    final List<Event> visibleEvents = widget.eventService.sortEvents(
      filtered,
      byFreeSeats: _sortByFreeSeats,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Поиск мероприятий по названию...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: _categories.map((String category) {
              final bool isSelected = _selectedCategory == category;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategory = category;
                    });
                  },
                ),
              );
            }).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              FilterChip(
                label: Text(
                  'Избранное (${widget.eventService.favoriteEventIds.length})',
                ),
                selected: _onlyFavorites,
                onSelected: (bool value) {
                  setState(() {
                    _onlyFavorites = value;
                  });
                },
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _sortByFreeSeats = !_sortByFreeSeats;
                  });
                },
                icon: const Icon(Icons.sort, size: 18),
                label: Text(_sortByFreeSeats ? 'По местам' : 'По дате'),
              ),
            ],
          ),
        ),
        Expanded(
          child: visibleEvents.isEmpty
              ? const Center(
                  child: Text(
                    'Мероприятия по выбранным параметрам не найдены.',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: visibleEvents.length,
                  itemBuilder: (BuildContext context, int index) {
                    final Event event = visibleEvents[index];
                    final bool isFav = widget.eventService.isFavorite(event.id);
                    final int freeSeats = widget.eventService.getFreeSeats(event);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EventDetailPage(
                                event: event,
                                eventService: widget.eventService,
                              ),
                            ),
                          );
                          widget.onDataChanged();
                          setState(() {});
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.indigo.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      event.category,
                                      style: TextStyle(
                                        color: Colors.indigo.shade700,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: Icon(
                                      isFav
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: isFav ? Colors.red : Colors.grey,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        widget.eventService
                                            .toggleFavorite(event.id);
                                      });
                                    },
                                  ),
                                ],
                              ),
                              Text(
                                event.title,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                event.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.grey.shade700),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today,
                                    size: 15,
                                    color: Colors.indigo,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    event.formattedDate,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  const Spacer(),
                                  Text(
                                    freeSeats > 0
                                        ? 'Свободно мест: $freeSeats'
                                        : 'Мест нет (очередь)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: freeSeats > 0
                                          ? Colors.green.shade700
                                          : Colors.orange.shade800,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
