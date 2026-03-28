import 'package:cloud_firestore/cloud_firestore.dart';
import 'player.dart';

class MatchAction {
  final int positionNumber;
  final String time;
  final String actionTeam;
  final int actionQuarter;
  final String playerName;
  final String action;

  MatchAction({
    required this.positionNumber,
    required this.time,
    required this.actionTeam,
    required this.actionQuarter,
    required this.playerName,
    required this.action,
  });

  factory MatchAction.fromMap(Map<String, dynamic> map) {
    return MatchAction(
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
  final List<MatchAction> actions;
  final List<Player> players;

  Team({
    required this.name,
    required this.actions,
    required this.players,
  });

  factory Team.fromMap(Map<String, dynamic> map) {
    List<MatchAction> actionsList = [];
    if (map['actions'] != null && map['actions'] is List) {
      actionsList = (map['actions'] as List)
          .map((action) => MatchAction.fromMap(action as Map<String, dynamic>))
          .toList();
    }

    List<Player> playersList = [];
    if (map['players'] != null && map['players'] is List) {
      playersList = (map['players'] as List)
          .map((player) => Player.fromMap(player as Map<String, dynamic>))
          .toList();
    }

    return Team(
      name: map['name'] ?? '',
      actions: actionsList,
      players: playersList,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'actions': actions.map((action) => action.toMap()).toList(),
      'players': players.map((player) => player.toMap()).toList(),
    };
  }

  Team copyWith({
    String? name,
    List<MatchAction>? actions,
    List<Player>? players,
  }) {
    return Team(
      name: name ?? this.name,
      actions: actions ?? this.actions,
      players: players ?? this.players,
    );
  }
}

class Match {
  final String id;
  final Team home;
  final Team away;
  final String status;
  final DateTime date;
  final String? winner;
  final String? homeScore;
  final String? awayScore;
  final int currentQuarter;
  final DateTime? startTime;
  final bool matchStarted;
  final MatchAction? lastAction;

  Match({
    required this.id,
    required this.home,
    required this.away,
    required this.status,
    required this.date,
    this.winner,
    this.homeScore,
    this.awayScore,
    this.currentQuarter = 1,
    this.startTime,
    this.matchStarted = false,
    this.lastAction,
  });

  factory Match.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // Ensure we have valid team data
    Map<String, dynamic> homeData = data['home'] is Map ? data['home'] : {};
    Map<String, dynamic> awayData = data['away'] is Map ? data['away'] : {};

    // Parse last action if exists
    MatchAction? lastAction;
    if (data['lastAction'] != null && data['lastAction'] is Map) {
      lastAction = MatchAction.fromMap(data['lastAction'] as Map<String, dynamic>);
    }

    return Match(
      id: doc.id,
      home: Team.fromMap(homeData),
      away: Team.fromMap(awayData),
      status: data['status'] ?? '',
      date: data['date'] is Timestamp 
          ? (data['date'] as Timestamp).toDate()
          : DateTime.now(),
      winner: data['winner'],
      homeScore: data['homeScore'],
      awayScore: data['awayScore'],
      currentQuarter: data['currentQuarter'] ?? 1,
      startTime: data['startTime'] is Timestamp 
          ? (data['startTime'] as Timestamp).toDate()
          : null,
      matchStarted: data['matchStarted'] ?? false,
      lastAction: lastAction,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'home': home.toMap(),
      'away': away.toMap(),
      'status': status,
      'date': Timestamp.fromDate(date),
      'winner': winner,
      'homeScore': homeScore,
      'awayScore': awayScore,
      'currentQuarter': currentQuarter,
      'startTime': startTime != null ? Timestamp.fromDate(startTime!) : null,
      'matchStarted': matchStarted,
      'lastAction': lastAction?.toMap(),
    };
  }

  Match copyWith({
    String? id,
    Team? home,
    Team? away,
    String? status,
    DateTime? date,
    String? winner,
    String? homeScore,
    String? awayScore,
    int? currentQuarter,
    DateTime? startTime,
    bool? matchStarted,
    MatchAction? lastAction,
  }) {
    return Match(
      id: id ?? this.id,
      home: home ?? this.home,
      away: away ?? this.away,
      status: status ?? this.status,
      date: date ?? this.date,
      winner: winner ?? this.winner,
      homeScore: homeScore ?? this.homeScore,
      awayScore: awayScore ?? this.awayScore,
      currentQuarter: currentQuarter ?? this.currentQuarter,
      startTime: startTime ?? this.startTime,
      matchStarted: matchStarted ?? this.matchStarted,
      lastAction: lastAction ?? this.lastAction,
    );
  }
} 