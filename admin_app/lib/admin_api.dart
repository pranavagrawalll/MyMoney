import 'package:supabase_flutter/supabase_flutter.dart';

class AdminApiException implements Exception {
  const AdminApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AdminApi {
  AdminApi(this.client);

  final SupabaseClient client;

  Future<dynamic> call(
    String action, {
    Map<String, dynamic> params = const {},
  }) async {
    try {
      final response = await client.functions.invoke(
        'admin-api',
        body: {'action': action, 'params': params},
      );
      final payload = response.data;
      if (payload is Map && payload['error'] != null) {
        throw AdminApiException(payload['message']?.toString() ?? payload['error'].toString());
      }
      if (payload is Map && payload.containsKey('data')) return payload['data'];
      return payload;
    } on FunctionException catch (error) {
      final details = error.details;
      if (details is Map) {
        throw AdminApiException(
          details['message']?.toString() ?? details['error']?.toString() ?? error.reasonPhrase ?? 'Admin request failed',
        );
      }
      throw AdminApiException(error.reasonPhrase ?? 'Admin request failed');
    } on AdminApiException {
      rethrow;
    } catch (error) {
      throw AdminApiException(error.toString());
    }
  }
}