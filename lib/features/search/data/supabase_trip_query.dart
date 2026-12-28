import '../../../core/config.dart';

/// Calls the `parse-trip-search` edge function. The model key stays on the server.
Future<Map<String, dynamic>> askTripSearchFunction(String text, DateTime today) async {
  final response = await sb.functions.invoke(
    'parse-trip-search',
    body: {'text': text, 'today': today.toIso8601String().substring(0, 10)},
  );
  return Map<String, dynamic>.from(response.data as Map);
}
