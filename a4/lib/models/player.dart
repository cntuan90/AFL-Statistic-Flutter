class Player {
  final String playerName;
  final int positionNumber;
  final bool injuryStatus;

  Player({
    required this.playerName,
    required this.positionNumber,
    this.injuryStatus = false,
  });

  factory Player.fromMap(Map<String, dynamic> map) {
    return Player(
      playerName: map['playerName'] ?? '',
      positionNumber: map['positionNumber'] ?? 0,
      injuryStatus: map['injuryStatus'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'playerName': playerName,
      'positionNumber': positionNumber,
      'injuryStatus': injuryStatus,
    };
  }

  Player copyWith({
    String? playerName,
    int? positionNumber,
    bool? injuryStatus,
  }) {
    return Player(
      playerName: playerName ?? this.playerName,
      positionNumber: positionNumber ?? this.positionNumber,
      injuryStatus: injuryStatus ?? this.injuryStatus,
    );
  }
} 