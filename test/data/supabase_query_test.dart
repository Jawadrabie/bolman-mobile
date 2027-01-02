import 'dart:convert';

import 'package:bolman_mobile/features/booking/data/supabase_booking_repository.dart';
import 'package:bolman_mobile/features/search/data/supabase_trip_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Checks what the real repositories ask the server for, without a server.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final requests = <Uri>[];

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://test.invalid',
      anonKey: 'test',
      httpClient: MockClient((request) async {
        requests.add(request.url);
        return http.Response(jsonEncode(<Object>[]), 200,
            request: request, headers: {'content-type': 'application/json'});
      }),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
        detectSessionInUri: false,
      ),
      debug: false,
    );
  });

  tearDownAll(() => Supabase.instance.dispose());
  setUp(requests.clear);

  Map<String, String> lastQuery() => requests.single.queryParameters;

  // supabase-dart sorts descending unless told otherwise, and the server applies
  // the row limit after sorting: the home screen showed the furthest trips.
  test('upcoming trips and offers ask for the soonest first, from now in UTC', () async {
    for (final load in [SupabaseTripRepository().upcoming, SupabaseTripRepository().offers]) {
      requests.clear();
      await load();
      expect(lastQuery()['order'], startsWith('departure_datetime.asc'));
      expect(lastQuery()['departure_datetime'], allOf(startsWith('gte.'), endsWith('Z')));
    }
  });

  test('stops, cities and tickets come in ascending order', () async {
    await SupabaseTripRepository().stops('trip');
    expect(lastQuery()['order'], startsWith('order_stop.asc'));
    requests.clear();
    await SupabaseCityRepository().cities();
    expect(lastQuery()['order'], startsWith('name.asc'));
    requests.clear();
    await SupabaseBookingRepository().tickets('booking');
    expect(lastQuery()['order'], startsWith('created_at.asc'));
  });
}
