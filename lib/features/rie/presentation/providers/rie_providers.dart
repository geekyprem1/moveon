import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/providers.dart';
import '../../data/rie_repository.dart';
import '../../application/rie_service.dart';
import '../../domain/models/rie_snapshot.dart';

// ── Repository Provider ───────────────────────────────────────────────────

final rieRepositoryProvider = Provider<RIERepository>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return RIERepository(firestore: firestore);
});

// ── Service Provider ──────────────────────────────────────────────────────

final rieServiceProvider = Provider<RIEService>((ref) {
  return RIEService(
    rieRepository: ref.read(rieRepositoryProvider),
    authRepository: ref.read(authRepositoryProvider),
    moodRepository: ref.read(moodRepositoryProvider),
    journalRepository: ref.read(journalRepositoryProvider),
    firestore: ref.read(firestoreProvider),
    notificationService: ref.read(notificationServiceProvider),
  );
});

// ── Snapshot Stream Provider ──────────────────────────────────────────────

/// Streams the latest RIE snapshot from Firestore in real-time.
/// Used by Dashboard, Analytics, and Coach screens.
final rieSnapshotProvider = StreamProvider<RIESnapshot?>((ref) {
  final user = ref.watch(appUserProvider).value;
  if (user == null) return Stream.value(null);

  final repo = ref.watch(rieRepositoryProvider);
  return repo.watchLatestSnapshot(user.uid);
});

// ── Auto-Trigger Provider (listens to upstream data changes) ─────────────

/// Side-effect provider that watches journal and SOS changes and
/// automatically triggers RIE recalculation.
/// Must be read/watched at the app root level to activate.
final rieAutoTriggerProvider = Provider<void>((ref) {
  final user = ref.watch(appUserProvider).value;
  if (user == null) return;

  // Watch journal list — trigger on new entry
  ref.listen(journalListProvider, (previous, next) {
    final prevCount = previous?.value?.length ?? 0;
    final nextCount = next.value?.length ?? 0;
    if (nextCount > prevCount) {
      ref
          .read(rieServiceProvider)
          .maybeRecalculate(user.uid, RIETrigger.journalCreated);
    }
  });

  // Watch SOS clicks — trigger on new click
  ref.listen(emergencyClicksProvider, (previous, next) {
    final prevCount = previous?.value?.length ?? 0;
    final nextCount = next.value?.length ?? 0;
    if (nextCount > prevCount) {
      ref
          .read(rieServiceProvider)
          .maybeRecalculate(user.uid, RIETrigger.sosActivated);
    }
  });
});
