import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/models/rie_snapshot.dart';

/// Repository for persisting and retrieving RIE snapshots from Firestore.
/// The 'latest' document is always overwritten on each recalculation.
/// Firestore path: users/{uid}/rie_snapshots/latest
class RIERepository {
  final FirebaseFirestore _firestore;

  RIERepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _snapshotCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('rie_snapshots');

  /// Persist snapshot as the latest document (overwrites on each recalculation)
  Future<void> saveSnapshot(String uid, RIESnapshot snapshot) async {
    await _snapshotCollection(uid).doc('latest').set(snapshot.toJson());
  }

  /// Stream real-time updates to the latest snapshot
  Stream<RIESnapshot?> watchLatestSnapshot(String uid) {
    return _snapshotCollection(uid).doc('latest').snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return RIESnapshot.fromJson(doc.data()!);
    });
  }

  /// One-time fetch of the latest snapshot (for initial load)
  Future<RIESnapshot?> getLatestSnapshot(String uid) async {
    try {
      final doc = await _snapshotCollection(uid).doc('latest').get();
      if (!doc.exists || doc.data() == null) return null;
      return RIESnapshot.fromJson(doc.data()!);
    } catch (_) {
      return null;
    }
  }
}
