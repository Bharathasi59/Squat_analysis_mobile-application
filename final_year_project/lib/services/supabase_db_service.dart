import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseDBService {
  static final SupabaseClient _db = Supabase.instance.client;

  // ✅ Static so progress_screen can call SupabaseDBService.getProfile() etc.
  static const String userId = 'user1';

  // ═══════════════════════ PROFILE ═══════════════════════════════════════════

  static Future<Map<String, dynamic>?> getProfile() async {
    try {
      final res = await _db
          .from('profiles')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      return res;
    } catch (e) {
      print('getProfile error: $e');
      return null;
    }
  }

  static Future<double?> saveProfile({
    required String name,
    required int? age,
    required double? height,
    required double? weight,
  }) async {
    try {
      double? bmi;
      if (height != null && weight != null && height > 0) {
        bmi = weight / ((height / 100) * (height / 100));
      }

      await _db.from('profiles').upsert({
        'user_id':   userId,
        'name':      name,
        'age':       age,
        'height_cm': height,
        'weight_kg': weight,
        'bmi':       bmi,
      });

      return bmi;
    } catch (e) {
      print('saveProfile error: $e');
      return null;
    }
  }

  // ═══════════════════════ SESSION ═══════════════════════════════════════════

  static Future<double?> logSession({
    required String exercise,
    required double weight,
    required int reps,
    required int sets,
    String? notes,
  }) async {
    try {
      // Epley formula — if reps == 1 the weight IS the 1RM
      final double orm = reps == 1 ? weight : weight * (1 + reps / 30);

      await _db.from('sessions').insert({
        'user_id':   userId,
        'exercise':  exercise,
        'weight_kg': weight,
        'reps':      reps,
        'sets':      sets,
        'orm':       double.parse(orm.toStringAsFixed(1)),
        'notes':     notes,
      });

      return orm;
    } catch (e) {
      print('logSession error: $e');
      return null;
    }
  }

  // ═══════════════════════ HISTORY ═══════════════════════════════════════════

  static Future<Map<String, List<Map<String, dynamic>>>> getHistory() async {
    try {
      final res = await _db
          .from('sessions')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: true);

      final Map<String, List<Map<String, dynamic>>> grouped = {
        'squat':    [],
        'bench':    [],
        'deadlift': [],
      };

      for (final e in res) {
        final ex = e['exercise'] as String? ?? '';
        if (!grouped.containsKey(ex)) continue;
        grouped[ex]!.add({
          'date':      (e['created_at'] as String).substring(0, 10),
          'orm':       (e['orm'] as num).toDouble(),
          'weight_kg': (e['weight_kg'] as num).toDouble(),
          'reps':      e['reps'] as int,
          'sets':      e['sets'] as int,
          'notes':     e['notes'],
        });
      }

      return grouped;
    } catch (e) {
      print('getHistory error: $e');
      return {'squat': [], 'bench': [], 'deadlift': []};
    }
  }

  // ═══════════════════════ SUMMARY ═══════════════════════════════════════════

  static Future<Map<String, dynamic>> getSummary() async {
    try {
      final res = await _db
          .from('sessions')
          .select()
          .eq('user_id', userId);

      // ✅ Initialize with typed values — avoids null comparison crash
      final Map<String, Map<String, dynamic>> lifts = {
        'squat':    {'best_orm': 0.0, 'sessions': 0},
        'bench':    {'best_orm': 0.0, 'sessions': 0},
        'deadlift': {'best_orm': 0.0, 'sessions': 0},
      };

      for (final e in res) {
        final ex  = e['exercise'] as String? ?? '';
        if (!lifts.containsKey(ex)) continue;
        final orm = (e['orm'] as num).toDouble();

        lifts[ex]!['sessions'] = (lifts[ex]!['sessions'] as int) + 1;

        // ✅ Safe comparison — both values are now always doubles
        if (orm > (lifts[ex]!['best_orm'] as double)) {
          lifts[ex]!['best_orm'] = orm;
        }
      }

      // ✅ Return null for best_orm when no sessions logged (matches UI expectation)
      for (final ex in lifts.keys) {
        if ((lifts[ex]!['sessions'] as int) == 0) {
          lifts[ex]!['best_orm'] = null;
        }
      }

      return {'lifts': lifts};
    } catch (e) {
      print('getSummary error: $e');
      return {};
    }
  }
}
