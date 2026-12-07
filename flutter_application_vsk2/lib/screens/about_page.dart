import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Страница «О приложении» со строгим расположением элементов:
/// - текст у левого края;
/// - кнопка GitHub по центру;
/// - кнопка сайта СмолГУ справа;
/// - изображение котика по центру снизу с отступом 42 px и реакцией на нажатие.
class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  // Ссылки вынесены в отдельные переменные для удобного изменения
  static const String githubUrl = 'https://github.com/DaniilAbramov';
  static const String smolguUrl = 'https://smolgu.ru';

  static const String _defaultText =
      'Campus Events — учебное приложение СмолГУ для просмотра университетских '
      'мероприятий, регистрации на них и управления своими записями.';
  static const String _catText = 'Это котик';

  bool _isCatTapped = false;

  Future<void> _openUrl(String rawUrl) async {
    final Uri uri = Uri.parse(rawUrl);
    final bool launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось открыть ссылку: $rawUrl')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('О приложении'),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          children: [
            // 1. Текст расположен у левого края
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _isCatTapped ? _catText : _defaultText,
                style: TextStyle(
                  fontSize: _isCatTapped ? 22 : 16,
                  fontWeight:
                      _isCatTapped ? FontWeight.bold : FontWeight.normal,
                  color: _isCatTapped ? Colors.deepOrange : Colors.black87,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 2. Кнопка GitHub находится по центру
            Center(
              child: ElevatedButton.icon(
                onPressed: () => _openUrl(githubUrl),
                icon: const Icon(Icons.code),
                label: const Text('GitHub'),
              ),
            ),
            const SizedBox(height: 16),

            // 3. Кнопка перехода на сайт СмолГУ расположена справа
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () => _openUrl(smolguUrl),
                icon: const Icon(Icons.language),
                label: const Text('Сайт СмолГУ'),
              ),
            ),

            const Spacer(),

            // 4. В нижней части экрана — изображение котика по центру,
            // с отступом 42 пикселя от нижнего края.
            Padding(
              padding: const EdgeInsets.only(bottom: 42),
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isCatTapped = !_isCatTapped;
                    });
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          'assets/cat.jpg',
                          width: 160,
                          height: 160,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Нажми на котика',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
