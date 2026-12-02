import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/recurring.dart';

/// Recurring rules live in their own document so they travel with the account
/// without touching the transaction snapshot contract.
class RulesSync {
  RulesSync(this.uid);
  final String uid;

  DocumentReference<Map<String, dynamic>> get _doc => FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('data')
      .doc('recurring');

  Future<void> push(List<RecurringRule> rules) async {
    await _doc.set({
      'items': [for (final r in rules) r.toJson()],
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<List<RecurringRule>?> pull() async {
    final snap = await _doc.get();
    if (!snap.exists) return null;
    final raw = snap.data()?['items'];
    if (raw is! List) return null;
    return [
      for (final e in raw)
        RecurringRule.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
  }
}
