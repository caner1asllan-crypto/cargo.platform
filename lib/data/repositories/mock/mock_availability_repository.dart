import '../../data_exception.dart';
import '../../mock/mock_backend_state.dart';
import '../../models/booking.dart';
import '../../models/enums.dart';
import '../../models/vehicle_availability.dart';
import '../availability_repository.dart';

class MockAvailabilityRepository implements AvailabilityRepository {
  MockAvailabilityRepository({
    required this.backend,
    this.latency = Duration.zero,
  });

  final MockBackendState backend;
  final Duration latency;

  @override
  Future<List<VehicleAvailabilityWindow>> getAvailability(
    String vehicleId, {
    required DateTime from,
    required DateTime to,
  }) async {
    await _wait();
    if (!to.isAfter(from)) {
      throw const DataException(
        'Müsaitlik tarih aralığı geçersiz.',
        code: 'invalid_availability_range',
      );
    }
    final windows = <VehicleAvailabilityWindow>[
      for (final block in backend.availabilityBlocks)
        if (block.vehicleId == vehicleId && block.overlaps(from, to)) block,
      for (final booking in backend.bookings)
        if (booking.vehicleId == vehicleId &&
            booking.blocksAvailability &&
            booking.overlaps(from, to))
          _bookingWindow(booking),
    ]..sort((first, second) => first.startAt.compareTo(second.startAt));
    return List<VehicleAvailabilityWindow>.unmodifiable(windows);
  }

  @override
  Future<bool> isAvailable(
    String vehicleId, {
    required DateTime startAt,
    required DateTime endAt,
  }) async {
    await _wait();
    if (!endAt.isAfter(startAt)) return false;
    return !backend.hasBookingConflict(vehicleId, startAt, endAt) &&
        !backend.hasAvailabilityBlockConflict(vehicleId, startAt, endAt);
  }

  @override
  Future<VehicleAvailabilityWindow> addBusinessBlock(
    AvailabilityBlockDraft draft,
  ) async {
    await _wait();
    return backend.runExclusive<VehicleAvailabilityWindow>(
      'vehicle-booking:${draft.vehicleId}',
      () {
        if (backend.hasBookingConflict(
              draft.vehicleId,
              draft.startAt,
              draft.endAt,
            ) ||
            backend.hasAvailabilityBlockConflict(
              draft.vehicleId,
              draft.startAt,
              draft.endAt,
            )) {
          throw const DataException(
            'Bu tarih aralığında rezervasyon veya başka bir blok bulunuyor.',
            code: 'availability_conflict',
          );
        }
        final block = VehicleAvailabilityWindow(
          id: backend.nextId('availability'),
          vehicleId: draft.vehicleId,
          startAt: draft.startAt,
          endAt: draft.endAt,
          status: draft.status,
          reason: draft.reason,
          businessManaged: true,
        );
        backend.addAvailabilityBlock(block);
        return block;
      },
    );
  }

  @override
  Future<void> removeBusinessBlock(String blockId) async {
    await _wait();
    backend.removeAvailabilityBlock(blockId);
  }

  VehicleAvailabilityWindow _bookingWindow(Booking booking) {
    final status = switch (booking.status) {
      BookingStatus.active => VehicleAvailabilityStatus.inUse,
      _ => VehicleAvailabilityStatus.reserved,
    };
    return VehicleAvailabilityWindow(
      id: 'booking-${booking.id}',
      vehicleId: booking.vehicleId,
      startAt: booking.startAt,
      endAt: booking.estimatedEndAt,
      status: status,
      reason: 'CarGo rezervasyonu',
    );
  }

  Future<void> _wait() => Future<void>.delayed(latency);
}
