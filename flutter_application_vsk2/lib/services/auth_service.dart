import 'package:firebase_auth/firebase_auth.dart';

/// Сервис для работы с Firebase Authentication.
/// Инкапсулирует вход, регистрацию, выход и понятную обработку ошибок.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Поток изменений состояния авторизации (вошёл / вышел).
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Текущий авторизованный пользователь (или null, если не вошёл).
  User? get currentUser => _auth.currentUser;

  /// Регистрация нового пользователя по email и паролю.
  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (displayName != null && displayName.trim().isNotEmpty) {
        await credential.user?.updateDisplayName(displayName.trim());
      }

      return credential;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    } catch (e) {
      throw Exception('Не удалось зарегистрироваться: $e');
    }
  }

  /// Вход в существующий аккаунт по email и паролю.
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    } catch (e) {
      throw Exception('Не удалось войти: $e');
    }
  }

  /// Выход из текущего аккаунта.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Преобразование кодов ошибок FirebaseAuth в понятные русские сообщения.
  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Некорректный формат электронной почты.';
      case 'user-disabled':
        return 'Этот аккаунт был отключён администратором.';
      case 'user-not-found':
        return 'Пользователь с такой почтой не найден.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Неверная электронная почта или пароль.';
      case 'email-already-in-use':
        return 'Аккаунт с такой почтой уже зарегистрирован.';
      case 'weak-password':
        return 'Слишком простой пароль (минимум 6 символов).';
      case 'network-request-failed':
        return 'Ошибка сети. Проверьте подключение к интернету.';
      case 'too-many-requests':
        return 'Слишком много попыток входа. Попробуйте немного позже.';
      default:
        return 'Ошибка авторизации (${e.code}): ${e.message ?? 'неизвестная ошибка'}';
    }
  }
}
