import 'package:cloud_firestore/cloud_firestore.dart';
import 'backup_service.dart';

/// One document per user holding the whole app state.
/// Same shape as a JSON backup, so both features share the model.
class CloudService {
  CloudService(this._uid);
  final String _uid;

  DocumentReference<Map<String, dynamic>> get _doc => FirebaseFirestore.instance
      .collection('users')
      .doc(_uid)
      .collection('data')
      .doc('snapshot');

  Future<void> push(BackupSnapshot s) => _doc.set({
    'formatVersion': BackupService.formatVersion,
    'exportedAt': s.exportedAt.toIso8601String(),
    'accounts': s.accounts.map((a) => a.toJson()).toList(),
    'transactions': s.transactions.map((t) => t.toJson()).toList(),
    'upcoming': s.upcoming.map((u) => u.toJson()).toList(),
    'budgets': s.budgets,
    'recurring': s.recurring.map((r) => r.toJson()).toList(),
  });

  Future<BackupSnapshot?> pull() async {
    final snap = await _doc.get();
    if (!snap.exists) return null;
    final d = snap.data();
    if (d == null) return null;
    // Reuse the tolerant backup parser: a single malformed value can never
    // throw and cause the cloud copy to be treated as empty.
    return BackupSnapshot.fromJson(d);
  }
}
