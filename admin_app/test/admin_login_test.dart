import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney_admin/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-publishable-key',
    );
  });

  testWidgets('shows admin sign-in without public registration', (tester) async {
    await tester.pumpWidget(const MyMoneyAdminApp());
    await tester.pump();

    expect(find.text('MyMoney Admin'), findsOneWidget);
    expect(find.text('Secure sign in'), findsOneWidget);
    expect(find.textContaining('registration is disabled'), findsOneWidget);
    expect(find.text('Sign up'), findsNothing);
  });
}