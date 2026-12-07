import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/event.dart';
import '../models/person.dart';
import '../models/registration.dart';
import '../services/event_service.dart';

/// Форма регистрации на мероприятие.
/// Использует 7 разных типов виджетов ввода данных:
/// 1) TextFormField (имя и email)
/// 2) Slider (возраст)
/// 3) DropdownButtonFormField (направление обучения)
/// 4) Radio (формат участия: очно / онлайн)
/// 5) Checkbox (согласие с правилами)
/// 6) Switch (получать уведомления)
/// 7) TextField (дополнительные предпочтения)
class EventRegistrationPage extends StatefulWidget {
  final Event event;
  final EventService eventService;

  const EventRegistrationPage({
    super.key,
    required this.event,
    required this.eventService,
  });

  @override
  State<EventRegistrationPage> createState() => _EventRegistrationPageState();
}

class _EventRegistrationPageState extends State<EventRegistrationPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  final TextEditingController _preferencesController = TextEditingController();

  double _age = 19;
  String _studyProgram = 'Прикладная информатика';
  String _participationFormat = 'Очно';
  bool _agreedToRules = false;
  bool _wantsNotifications = true;

  final List<String> _studyPrograms = const [
    'Прикладная информатика',
    'Программная инженерия',
    'Математика и информатика',
    'Экономика',
    'Лингвистика',
    'Дизайн',
  ];

  @override
  void initState() {
    super.initState();
    final User? user = FirebaseAuth.instance.currentUser;
    _fullNameController = TextEditingController(text: user?.displayName ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _preferencesController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_agreedToRules) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Необходимо подтвердить согласие с правилами участия.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final Student student = Student(
      name: _fullNameController.text.trim(),
      email: _emailController.text.trim(),
      studyProgram: _studyProgram,
    );

    final String preferencesText = _preferencesController.text.trim().isEmpty
        ? 'Нет дополнительных пожеланий'
        : _preferencesController.text.trim();

    final Registration registration = Registration(
      id: 'reg_${DateTime.now().millisecondsSinceEpoch}',
      event: widget.event,
      student: student,
      age: _age.round(),
      participationFormat: _participationFormat,
      agreedToRules: _agreedToRules,
      wantsNotifications: _wantsNotifications,
      preferences: preferencesText,
    );

    widget.eventService.addRegistration(registration);

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Регистрация подтверждена'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Мероприятие: ${widget.event.title}'),
                const Divider(),
                Text('Имя и фамилия: ${student.name}'),
                Text('Email: ${student.email}'),
                Text('Возраст: ${registration.age}'),
                Text('Направление: $_studyProgram'),
                Text('Формат участия: $_participationFormat'),
                Text(
                  'Согласие с правилами: ${_agreedToRules ? "Да" : "Нет"}',
                ),
                Text(
                  'Уведомления: ${_wantsNotifications ? "Включены" : "Отключены"}',
                ),
                Text('Предпочтения: $preferencesText'),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Отлично'),
            ),
          ],
        );
      },
    );

    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Регистрация на мероприятие'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.event.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // 1. TextFormField — Имя и фамилия
              TextFormField(
                controller: _fullNameController,
                decoration: const InputDecoration(
                  labelText: 'Имя и фамилия *',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().length < 2) {
                    return 'Введите имя и фамилию';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // 1. TextFormField — Электронная почта
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Электронная почта *',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) {
                  if (value == null || !value.contains('@')) {
                    return 'Введите корректный email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 2. Slider — Возраст
              Text(
                'Возраст: ${_age.round()} лет',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Slider(
                value: _age,
                min: 16,
                max: 45,
                divisions: 29,
                label: '${_age.round()}',
                onChanged: (double value) {
                  setState(() {
                    _age = value;
                  });
                },
              ),
              const SizedBox(height: 10),

              // 3. DropdownButtonFormField — Направление обучения
              DropdownButtonFormField<String>(
                initialValue: _studyProgram,
                decoration: const InputDecoration(
                  labelText: 'Направление обучения',
                  prefixIcon: Icon(Icons.school),
                  border: OutlineInputBorder(),
                ),
                items: _studyPrograms.map((String program) {
                  return DropdownMenuItem<String>(
                    value: program,
                    child: Text(program),
                  );
                }).toList(),
                onChanged: (String? value) {
                  if (value != null) {
                    setState(() {
                      _studyProgram = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // 4. Radio + RadioGroup — Формат участия (Очно / Онлайн)
              const Text(
                'Формат участия:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              RadioGroup<String>(
                groupValue: _participationFormat,
                onChanged: (String? value) {
                  if (value != null) {
                    setState(() {
                      _participationFormat = value;
                    });
                  }
                },
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _participationFormat = 'Очно';
                          });
                        },
                        child: const Row(
                          children: [
                            Radio<String>(value: 'Очно'),
                            Text('Очно'),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: widget.event.isOnlineAvailable
                            ? () {
                                setState(() {
                                  _participationFormat = 'Онлайн';
                                });
                              }
                            : null,
                        child: Row(
                          children: [
                            Radio<String>(
                              value: 'Онлайн',
                              enabled: widget.event.isOnlineAvailable,
                            ),
                            Text(
                              widget.event.isOnlineAvailable
                                  ? 'Онлайн'
                                  : 'Онлайн (недоступно)',
                              style: TextStyle(
                                color: widget.event.isOnlineAvailable
                                    ? Colors.black
                                    : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // 5. Checkbox — Согласие с правилами
              Row(
                children: [
                  Checkbox(
                    value: _agreedToRules,
                    onChanged: (bool? value) {
                      setState(() {
                        _agreedToRules = value ?? false;
                      });
                    },
                  ),
                  const Expanded(
                    child: Text('Я согласен с правилами проведения мероприятия'),
                  ),
                ],
              ),

              // 6. Switch — Необходимость получать уведомления
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text('Получать уведомления о мероприятии'),
                  ),
                  Switch(
                    value: _wantsNotifications,
                    onChanged: (bool value) {
                      setState(() {
                        _wantsNotifications = value;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 7. TextField — Дополнительные предпочтения
              TextField(
                controller: _preferencesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Дополнительные предпочтения',
                  hintText: 'Например: нужна розетка для ноутбука или место в первом ряду',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitForm,
                  child: const Text('Отправить'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
