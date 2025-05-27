import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../models/match.dart';

class MatchProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Match> _matches = [];
  StreamSubscription? _subscription;
  bool _loading = true;

  List<Match> get matches => _matches;
  bool get loading => _loading;

  MatchProvider() {
    _setupFirestoreListener();
  }

  void _setupFirestoreListener() {
    print("Setting up Firestore listener...");
    _subscription = _firestore
        .collection('matches')
        .where('status', isNotEqualTo: 'Ended')
        .snapshots()
        .listen((snapshot) {
      print("Found ${snapshot.docs.length} documents");

      _matches = snapshot.docs.map((doc) {
        print("Processing document: ${doc.id}");
        print("Document data: ${doc.data()}");
        
        try {
          final match = Match.fromFirestore(doc);
          print("Successfully created match: ${match.home.name} vs ${match.away.name}");
          print("Home team actions: ${match.home.actions.length}");
          print("Away team actions: ${match.away.actions.length}");
          return match;
        } catch (e, stackTrace) {
          print("Error processing document ${doc.id}: $e");
          print("Stack trace: $stackTrace");
          rethrow;
        }
      }).toList();

      print("Successfully loaded ${_matches.length} matches");
      _loading = false;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
