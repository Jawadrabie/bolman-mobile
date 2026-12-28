import '../../search/domain/trip.dart';
import '../../tickets/domain/ticket.dart';
import 'driver_manifest_row.dart';
import 'driver_trip_utils.dart';

abstract class DriverRepository {
  Future<List<Trip>> trips();
  Future<List<Trip>> pastTrips({DateTime? from, DateTime? to});
  Future<List<DriverManifestRow>> manifest(String tripId);
  Future<void> completeTrip(String tripId);
  Future<ScanResult> scan(String token, {String? expectedTripId});

  Future<Trip?> currentTrip() async => pickDriverCurrentTrip(await trips());
}
