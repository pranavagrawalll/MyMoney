import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/feedback/services/feedback_submission_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedSessionStorage extends SecureSessionStorage {
  _FixedSessionStorage() : super(isTestEnvironmentOverride: true);

  @override
  Future<CloudAuthSession?> readCloudSession(String accountId) async =>
      const CloudAuthSession(
        userId: '00000000-0000-4000-8000-000000000001',
        accessToken: 'test-access-token',
        refreshToken: '',
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    '404 reports missing feedback table without exposing PostgREST details',
    () async {
      SharedPreferences.setMockInitialValues({});
      Map<String, dynamic>? submittedRow;
      final client = MockClient((request) async {
        expect(request.url.path, '/rest/v1/app_feedback');
        submittedRow = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'code': 'PGRST205',
            'message':
                'Could not find the table public.app_feedback in schema cache',
          }),
          404,
          headers: {'content-type': 'application/json'},
        );
      });
      final service = FeedbackSubmissionService(
        client: client,
        sessionStorage: _FixedSessionStorage(),
      );
      addTearDown(service.close);
      final now = DateTime.utc(2026, 12, 21);
      final account = UserAccount(
        id: 'local-account',
        username: 'test-user',
        fullName: 'Test User',
        occupation: 'Tester',
        email: 'test@example.com',
        passwordHash: 'hash',
        passwordSalt: 'salt',
        createdAt: now,
        updatedAt: now,
      );

      await expectLater(
        service.submit(
          account: account,
          type: 'Bug Report',
          title: 'Unable to save feedback',
          message: 'The service returns a missing table error for feedback.',
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('required Supabase migration may not be deployed'),
          ),
        ),
      );

      expect(submittedRow, isNotNull);
      expect(submittedRow!.keys.toSet(), {
        'id',
        'user_id',
        'feedback_type',
        'rating',
        'title',
        'message',
        'contact_email',
        'attachment_path',
      });
    },
  );
}
