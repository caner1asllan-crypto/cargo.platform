import 'package:cargo_mobile/data/data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps the final summary available after the active-rental stream becomes
/// null. A real backend would expose a rental-by-id endpoint instead.
final completedRentalSnapshotProvider = StateProvider<Rental?>((ref) => null);
