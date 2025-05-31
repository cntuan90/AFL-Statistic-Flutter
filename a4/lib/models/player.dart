class Player {
  final String playerName;
  final int positionNumber;
  final bool injuryStatus;
  final String image;  // Base64 encoded image string

  Player({
    required this.playerName,
    required this.positionNumber,
    this.injuryStatus = false,
    this.image = '',
  });

  factory Player.fromMap(Map<String, dynamic> map) {
    return Player(
      playerName: map['playerName'] ?? '',
      positionNumber: map['positionNumber'] ?? 0,
      injuryStatus: map['injuryStatus'] ?? false,
      image: map['image'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'playerName': playerName,
      'positionNumber': positionNumber,
      'injuryStatus': injuryStatus,
      'image': image,
    };
  }

  Player copyWith({
    String? playerName,
    int? positionNumber,
    bool? injuryStatus,
    String? image,
  }) {
    return Player(
      playerName: playerName ?? this.playerName,
      positionNumber: positionNumber ?? this.positionNumber,
      injuryStatus: injuryStatus ?? this.injuryStatus,
      image: image ?? this.image,
    );
  }
} 