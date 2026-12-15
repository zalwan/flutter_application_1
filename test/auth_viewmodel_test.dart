import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uas_rizal/viewmodels/auth_viewmodel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthViewModel.isValidEmail', () {
    test('menerima alamat valid', () {
      expect(AuthViewModel.isValidEmail('rizal@example.com'), isTrue);
      expect(AuthViewModel.isValidEmail('a.b@mail.unpam.ac.id'), isTrue);
    });

    test('menolak alamat tanpa @ dan tanpa TLD', () {
      expect(AuthViewModel.isValidEmail('rizal.example.com'), isFalse);
      expect(AuthViewModel.isValidEmail('rizal@'), isFalse);
      expect(AuthViewModel.isValidEmail('rizal@mail'), isFalse);
      expect(AuthViewModel.isValidEmail(''), isFalse);
      expect(AuthViewModel.isValidEmail(null), isFalse);
    });
  });

  group('signInAsGuestDemo', () {
    test('tetap lokal meski Supabase terkonfigurasi', () async {
      final prefs = await SharedPreferences.getInstance();
      final auth = AuthViewModel(supabaseConfigured: true, prefs: prefs);
      addTearDown(auth.dispose);

      final ok = await auth.signInAsGuestDemo();

      expect(ok, isTrue);
      expect(auth.isSignedIn, isTrue);
      expect(auth.isDemoMode, isTrue);
      expect(auth.email, 'rizal.demo@uas.unpam.ac.id');
      expect(auth.error, isNull);
    });

    test('signOut membersihkan sesi demo', () async {
      final prefs = await SharedPreferences.getInstance();
      final auth = AuthViewModel(supabaseConfigured: false, prefs: prefs);
      addTearDown(auth.dispose);

      await auth.signInAsGuestDemo();
      await auth.signOut();

      expect(auth.isSignedIn, isFalse);
      expect(prefs.getString('uas_rizal.auth.localUser'), isNull);
    });
  });
}
