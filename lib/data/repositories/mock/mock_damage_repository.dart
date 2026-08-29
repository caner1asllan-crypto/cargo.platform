import '../../data_exception.dart';
import '../../mock/mock_backend_state.dart';
import '../../models/vehicle_damage.dart';
import '../damage_repository.dart';

class MockDamageRepository implements DamageRepository {
  MockDamageRepository({required this.backend, this.latency = Duration.zero});

  final MockBackendState backend;
  final Duration latency;

  @override
  Future<List<VehicleDamage>> getVehicleDamages(String vehicleId) async {
    await _wait();
    return List<VehicleDamage>.unmodifiable(
      backend.knownDamages.where(
        (damage) =>
            damage.vehicleId == vehicleId &&
            damage.status != VehicleDamageStatus.resolved,
      ),
    );
  }

  @override
  Future<List<DamageReport>> getDamageReports({String? vehicleId}) async {
    await _wait();
    return List<DamageReport>.unmodifiable(
      backend.damageReports.where(
        (report) => vehicleId == null || report.vehicleId == vehicleId,
      ),
    );
  }

  @override
  Future<DamageReport> reportDamage(DamageReportDraft draft) async {
    await _wait();
    if (draft.description.trim().length < 3 || draft.photoPaths.isEmpty) {
      throw const DataException(
        'Hasar açıklaması ve en az bir fotoğraf gereklidir.',
        code: 'invalid_damage_report',
      );
    }
    final booking = draft.bookingId == null
        ? null
        : backend.bookingById(draft.bookingId!);
    final rental = backend.activeRental;
    final validBooking =
        booking != null && booking.vehicleId == draft.vehicleId;
    final validRental =
        draft.rentalId != null &&
        rental?.id == draft.rentalId &&
        rental?.vehicleId == draft.vehicleId;
    if (!validBooking && !validRental) {
      throw const DataException(
        'Hasar kaydı rezervasyon veya kiralama ile eşleşmiyor.',
        code: 'damage_context_mismatch',
      );
    }
    final report = DamageReport(
      id: backend.nextId('damage-report'),
      vehicleId: draft.vehicleId,
      bookingId: draft.bookingId,
      rentalId: draft.rentalId,
      area: draft.area,
      description: draft.description.trim(),
      photoPaths: List<String>.unmodifiable(draft.photoPaths),
      observedAt: draft.observedAt,
      phase: draft.phase,
      status: VehicleDamageStatus.underReview,
    );
    backend.addDamageReport(report);
    return report;
  }

  Future<void> _wait() => Future<void>.delayed(latency);
}
