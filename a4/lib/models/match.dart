import 'package:cloud_firestore/cloud_firestore.dart';

class Action {
  final int positionNumber;
  final String time;
  final String actionTeam;
  final int actionQuarter;
  final String playerName;
  final String action;

  Action({
    required this.positionNumber,
    required this.time,
    required this.actionTeam,
    required this.actionQuarter,
    required this.playerName,
    required this.action,
  });

  factory Action.fromMap(Map<String, dynamic> map) {
    return Action(
      positionNumber: map['positionNumber'] ?? 0,
      time: map['time'] ?? '',
      actionTeam: map['actionTeam'] ?? '',
      actionQuarter: map['actionQuarter'] ?? 0,
      playerName: map['playerName'] ?? '',
      action: map['action'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'positionNumber': positionNumber,
      'time': time,
      'actionTeam': actionTeam,
      'actionQuarter': actionQuarter,
      'playerName': playerName,
      'action': action,
    };
  }
}

class Team {
  final String name;
  final List<Action> actions;

  Team({required this.name, required this.actions});

  factory Team.fromMap(Map<String, dynamic> map) {
    List<Action> actionsList = [];
    if (map['actions'] != null && map['actions'] is List) {
      actionsList = (map['actions'] as List)
          .map((action) => Action.fromMap(action as Map<String, dynamic>))
          .toList();
    }

    return Team(
      name: map['name'] ?? '',
      actions: actionsList,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'actions': actions.map((action) => action.toMap()).toList(),
    };
  }
}

class Match {
  final String id;
  final Team home;
  final Team away;
  final String status;
  final DateTime date;

  Match({
    required this.id,
    required this.home,
    required this.away,
    required this.status,
    required this.date,
  });

  factory Match.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // Ensure we have valid team data
    Map<String, dynamic> homeData = data['home'] is Map ? data['home'] : {};
    Map<String, dynamic> awayData = data['away'] is Map ? data['away'] : {};

    return Match(
      id: doc.id,
      home: Team.fromMap(homeData),
      away: Team.fromMap(awayData),
      status: data['status'] ?? '',
      date: data['date'] is Timestamp 
          ? (data['date'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'home': home.toMap(),
      'away': away.toMap(),
      'status': status,
      'date': Timestamp.fromDate(date),
    };
  }
} 