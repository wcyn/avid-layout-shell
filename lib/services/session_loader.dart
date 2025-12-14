import 'dart:convert';
import 'dart:developer';

import 'package:firebase_database/firebase_database.dart';

class SessionLoader {
  static final DatabaseReference _database = FirebaseDatabase.instance.ref();

  /// Get a realtime stream of UI spec updates for a design spec
  /// Path: design_specs/{userId}/{specId}
  /// Expects: JSON string stored in Firebase
  static Stream<Map<String, dynamic>> watchSession({
    required String userId,
    required String specId,
  }) {
    final path = 'design_specs/$userId/$specId';
    log('📡 Watching Firebase path: $path');

    return _database
        .child('design_specs')
        .child(userId)
        .child(specId)
        .onValue
        .map((event) {
          log('🔔 Firebase event received');

          if (event.snapshot.value == null) {
            log('❌ No data found at path: $path');
            throw Exception('Design spec not found');
          }

          final data = event.snapshot.value;
          log('✅ Data received from Firebase $data \nEnd of data');
          log('   Type: ${data.runtimeType}');

          // Expect JSON string
          if (data is! String) {
            log('❌ Expected JSON string, got ${data.runtimeType}');
            throw Exception('Design spec must be a JSON string');
          }

          log('📝 Parsing JSON (${data.length} chars)');

          try {
            final parsed = jsonDecode(data) as Map<String, dynamic>;
            log('✅ Parsed successfully');
            log('   Keys: ${parsed.keys.toList()}');
            return parsed;
          } catch (e) {
            log('❌ Parse error: $e');
            throw Exception('Invalid JSON: $e');
          }
        });
  }

  /// Load UI spec once (non-realtime)
  /// Path: design_specs/{userId}/{specId}
  /// Expects: JSON string stored in Firebase
  static Future<Map<String, dynamic>> loadSpecFromSession({
    required String userId,
    required String specId,
  }) async {
    final path = 'design_specs/$userId/$specId';
    log('📥 Loading from Firebase path: $path');

    final snapshot =
        await _database.child('design_specs').child(userId).child(specId).get();

    if (!snapshot.exists) {
      log('❌ No data found at path: $path');
      throw Exception('Design spec not found');
    }

    final data = snapshot.value;
    log('✅ Data loaded from Firebase2: $data');
    log('   Type: ${data.runtimeType}');

    // Expect JSON string
    if (data is! String) {
      log('❌ Expected JSON string, got ${data.runtimeType}');
      throw Exception('Design spec must be a JSON string');
    }

    log('📝 Parsing JSON (${data.length} chars)');

    try {
      final parsed = jsonDecode(data) as Map<String, dynamic>;
      log('✅ Parsed successfully');
      return parsed;
    } catch (e) {
      log('❌ Parse error: $e');
      throw Exception('Invalid JSON: $e');
    }
  }
}
