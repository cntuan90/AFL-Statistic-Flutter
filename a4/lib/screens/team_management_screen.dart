import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/match.dart';
import '../models/player.dart';
import 'edit_player_screen.dart';
import '../widgets/custom_toast.dart';

class TeamManagementScreen extends StatefulWidget {
  final Match match;
  final Function(Match) onMatchUpdated;

  const TeamManagementScreen({
    Key? key,
    required this.match,
    required this.onMatchUpdated,
  }) : super(key: key);

  @override
  State<TeamManagementScreen> createState() => _TeamManagementScreenState();
}

class _TeamManagementScreenState extends State<TeamManagementScreen> {
  late Match _match;
  List<Player> _homeTeamPlayers = [];
  List<Player> _awayTeamPlayers = [];
  List<Player> _filteredHomePlayers = [];
  List<Player> _filteredAwayPlayers = [];
  final TextEditingController _homeSearchController = TextEditingController();
  final TextEditingController _awaySearchController = TextEditingController();
  final _db = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _match = widget.match;
    _loadMatchData();
  }

  @override
  void dispose() {
    _homeSearchController.dispose();
    _awaySearchController.dispose();
    super.dispose();
  }

  Future<void> _loadMatchData() async {
    try {
      final doc = await _db.collection('matches').doc(_match.id).get();
      if (!doc.exists) return;

      final data = doc.data()!;
      final homeData = data['home'] as Map<String, dynamic>;
      final awayData = data['away'] as Map<String, dynamic>;
      final homePlayersData = homeData['players'] as List<dynamic>;
      final awayPlayersData = awayData['players'] as List<dynamic>;

      final homePlayers = homePlayersData.map((playerData) => Player(
            playerName: playerData['playerName'] as String,
            positionNumber: playerData['positionNumber'] as int,
            injuryStatus: playerData['injuryStatus'] as bool? ?? false,
            image: playerData['image'] as String? ?? '',
          )).toList();

      final awayPlayers = awayPlayersData.map((playerData) => Player(
            playerName: playerData['playerName'] as String,
            positionNumber: playerData['positionNumber'] as int,
            injuryStatus: playerData['injuryStatus'] as bool? ?? false,
            image: playerData['image'] as String? ?? '',
          )).toList();

      setState(() {
        _match = _match.copyWith(
          home: _match.home.copyWith(players: homePlayers),
          away: _match.away.copyWith(players: awayPlayers),
        );
        _homeTeamPlayers = homePlayers;
        _awayTeamPlayers = awayPlayers;
        _filteredHomePlayers = homePlayers;
        _filteredAwayPlayers = awayPlayers;
      });

      widget.onMatchUpdated(_match);
    } catch (e) {
      if (mounted) {
        CustomToast.show(
          context,
          'Error loading match data: $e',
          isError: true,
        );
      }
    }
  }

  void _filterHomePlayers(String query) {
    setState(() {
      _filteredHomePlayers = query.isEmpty
          ? _homeTeamPlayers
          : _homeTeamPlayers
              .where((player) =>
                  player.playerName.toLowerCase().contains(query.toLowerCase()))
              .toList();
    });
  }

  void _filterAwayPlayers(String query) {
    setState(() {
      _filteredAwayPlayers = query.isEmpty
          ? _awayTeamPlayers
          : _awayTeamPlayers
              .where((player) =>
                  player.playerName.toLowerCase().contains(query.toLowerCase()))
              .toList();
    });
  }

  Future<void> _deletePlayer(Player player, bool isHomeTeam) async {
    try {
      final updatedMatch = _match.copyWith(
        home: isHomeTeam
            ? _match.home.copyWith(
                players: _match.home.players
                    .where((p) => p.playerName != player.playerName)
                    .toList())
            : _match.home,
        away: !isHomeTeam
            ? _match.away.copyWith(
                players: _match.away.players
                    .where((p) => p.playerName != player.playerName)
                    .toList())
            : _match.away,
      );

      await _db.collection('matches').doc(_match.id).update(updatedMatch.toMap());

      setState(() {
        _match = updatedMatch;
        if (isHomeTeam) {
          _homeTeamPlayers.removeWhere((p) => p.playerName == player.playerName);
          _filteredHomePlayers.removeWhere((p) => p.playerName == player.playerName);
        } else {
          _awayTeamPlayers.removeWhere((p) => p.playerName == player.playerName);
          _filteredAwayPlayers.removeWhere((p) => p.playerName == player.playerName);
        }
      });

      widget.onMatchUpdated(_match);

      if (mounted) {
        CustomToast.show(
          context,
          '${player.playerName} deleted successfully',
        );
      }
    } catch (e) {
      if (mounted) {
        CustomToast.show(
          context,
          'Error deleting player: $e',
          isError: true,
        );
      }
    }
  }

  void _showDeleteConfirmation(Player player, bool isHomeTeam) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Player'),
        content: Text('Are you sure you want to delete ${player.playerName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deletePlayer(player, isHomeTeam);
            },
            child: const Text('Yes'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Management'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EditPlayerScreen(
                    match: _match,
                    onPlayerUpdated: () {
                      _loadMatchData();
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Home Team Section
          Expanded(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    _match.home.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: TextField(
                    controller: _homeSearchController,
                    decoration: const InputDecoration(
                      hintText: 'Search players...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: _filterHomePlayers,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _filteredHomePlayers.length,
                    itemBuilder: (context, index) {
                      final player = _filteredHomePlayers[index];
                      return ListTile(
                        title: Text('${player.playerName} (${player.positionNumber})'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => EditPlayerScreen(
                                      match: _match,
                                      player: player,
                                      isEditMode: true,
                                      onPlayerUpdated: () {
                                        _loadMatchData();
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () => _showDeleteConfirmation(player, true),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Away Team Section
          Expanded(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    _match.away.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: TextField(
                    controller: _awaySearchController,
                    decoration: const InputDecoration(
                      hintText: 'Search players...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: _filterAwayPlayers,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _filteredAwayPlayers.length,
                    itemBuilder: (context, index) {
                      final player = _filteredAwayPlayers[index];
                      return ListTile(
                        title: Text('${player.playerName} (${player.positionNumber})'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => EditPlayerScreen(
                                      match: _match,
                                      player: player,
                                      isEditMode: true,
                                      onPlayerUpdated: () {
                                        _loadMatchData();
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () => _showDeleteConfirmation(player, false),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} 