import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../models/match.dart';
import '../providers/match_provider.dart';
import 'dart:async';
import '../models/player.dart';
import 'team_management_screen.dart';
import 'stats_comparison_screen.dart';
import '../widgets/custom_toast.dart';

class RecordActionScreen extends StatefulWidget {
  final Match match;

  const RecordActionScreen({Key? key, required this.match}) : super(key: key);

  @override
  State<RecordActionScreen> createState() => _RecordActionScreenState();
}

class _RecordActionScreenState extends State<RecordActionScreen> {
  late Match _match;
  int? _selectedHomePlayerIndex;
  int? _selectedAwayPlayerIndex;
  String? _selectedTeam;
  late Timer _timer;
  String _elapsedTime = '00:00:00';
  DateTime? _startTime;
  bool _isQuarterRunning = false;

  @override
  void initState() {
    super.initState();
    _match = widget.match;
    if (_match.matchStarted && _match.startTime != null) {
      _startTime = _match.startTime;
      _isQuarterRunning = true;
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_startTime != null) {
        final now = DateTime.now();
        final difference = now.difference(_startTime!);
        setState(() {
          _elapsedTime = '${difference.inHours.toString().padLeft(2, '0')}:'
              '${(difference.inMinutes % 60).toString().padLeft(2, '0')}:'
              '${(difference.inSeconds % 60).toString().padLeft(2, '0')}';
        });
      }
    });
  }

  void _startMatch() async {
    // Validate minimum players requirement
    if (_match.home.players.length < 2 || _match.away.players.length < 2) {
      CustomToast.show(
        context,
        'Need at least 2 players each team to start!',
        isError: true,
      );
      return;
    }

    final now = DateTime.now();
    final updatedMatch = _match.copyWith(
      startTime: now,
      matchStarted: true,
      status: 'Live',
    );

    await FirebaseFirestore.instance
        .collection('matches')
        .doc(_match.id)
        .update(updatedMatch.toMap());

    setState(() {
      _match = updatedMatch;
      _startTime = now;
      _isQuarterRunning = true;
      _elapsedTime = '00:00:00';
    });
    _startTimer();
  }

  void _endQuarter() async {
    // Stop the current timer
    _timer.cancel();
    setState(() {
      _isQuarterRunning = false;
      _elapsedTime = '00:00:00';
    });

    if (_match.currentQuarter < 4) {
      final now = DateTime.now();
      final updatedMatch = _match.copyWith(
        currentQuarter: _match.currentQuarter + 1,
        startTime: now,
        matchStarted: false,
      );

      await FirebaseFirestore.instance
          .collection('matches')
          .doc(_match.id)
          .update(updatedMatch.toMap());

      setState(() {
        _match = updatedMatch;
        _startTime = now;
      });
    } else {
      _endMatch();
    }
  }

  void _endMatch() async {
    final homeGoals = _match.home.actions.where((a) => a.action == 'goal').length;
    final homeBehinds = _match.home.actions.where((a) => a.action == 'behind').length;
    final awayGoals = _match.away.actions.where((a) => a.action == 'goal').length;
    final awayBehinds = _match.away.actions.where((a) => a.action == 'behind').length;

    final homeTotal = homeGoals * 6 + homeBehinds;
    final awayTotal = awayGoals * 6 + awayBehinds;

    final homeScore = '$homeGoals . $homeBehinds ($homeTotal)';
    final awayScore = '$awayGoals . $awayBehinds ($awayTotal)';

    final winner = homeTotal > awayTotal
        ? _match.home.name
        : awayTotal > homeTotal
            ? _match.away.name
            : 'Draw';

    final updatedMatch = _match.copyWith(
      status: 'Ended',
      winner: winner,
      homeScore: homeScore,
      awayScore: awayScore,
      matchStarted: false,
    );

    await FirebaseFirestore.instance
        .collection('matches')
        .doc(_match.id)
        .update(updatedMatch.toMap());

    _timer.cancel();
    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _toggleInjuryStatus() {
    final selectedPlayer = _getSelectedPlayer();
    if (selectedPlayer == null) {
      CustomToast.show(
        context,
        'Please select a player first',
        isError: true,
      );
      return;
    }

    final updatedPlayers = _selectedTeam == 'HOME'
        ? _match.home.players.map((player) {
            if (player.positionNumber == selectedPlayer.positionNumber) {
              return player.copyWith(injuryStatus: !player.injuryStatus);
            }
            return player;
          }).toList()
        : _match.away.players.map((player) {
            if (player.positionNumber == selectedPlayer.positionNumber) {
              return player.copyWith(injuryStatus: !player.injuryStatus);
            }
            return player;
          }).toList();

    final updatedHomeTeam = _selectedTeam == 'HOME'
        ? Team(
            name: _match.home.name,
            actions: _match.home.actions,
            players: updatedPlayers,
          )
        : _match.home;

    final updatedAwayTeam = _selectedTeam == 'AWAY'
        ? Team(
            name: _match.away.name,
            actions: _match.away.actions,
            players: updatedPlayers,
          )
        : _match.away;

    final updatedMatch = _match.copyWith(
      home: updatedHomeTeam,
      away: updatedAwayTeam,
    );

    FirebaseFirestore.instance
        .collection('matches')
        .doc(_match.id)
        .update(updatedMatch.toMap());

    setState(() {
      _match = updatedMatch;
    });

    CustomToast.show(
      context,
      '${selectedPlayer.playerName} injury status updated to ${!selectedPlayer.injuryStatus}',
    );
  }

  void _recordAction(String actionType) async {
    if (!_match.matchStarted) {
      CustomToast.show(
        context,
        'Please start the quarter before recording actions',
        isError: true,
      );
      return;
    }

    final selectedPlayer = _getSelectedPlayer();
    if (selectedPlayer == null) {
      CustomToast.show(
        context,
        'Please select a player to record the action',
        isError: true,
      );
      return;
    }

    if (selectedPlayer.injuryStatus) {
      CustomToast.show(
        context,
        '${selectedPlayer.playerName} is injured, action cannot be recorded',
        isError: true,
      );
      return;
    }

    // Validate goal and behind actions
    if (actionType == 'goal') {
      if (_match.lastAction == null ||
          _match.lastAction!.action != 'kick' ||
          _match.lastAction!.positionNumber != selectedPlayer.positionNumber ||
          _match.lastAction!.actionTeam != _selectedTeam) {
        CustomToast.show(
          context,
          'Goal can only be recorded after a Kick \nwith a same player in a same team!',
          isError: true,
        );
        return;
      }
    } else if (actionType == 'behind') {
      if (_match.lastAction == null ||
          !['kick', 'hand'].contains(_match.lastAction!.action) ||
          _match.lastAction!.positionNumber != selectedPlayer.positionNumber ||
          _match.lastAction!.actionTeam != _selectedTeam) {
        CustomToast.show(
          context,
          'Behind can only be recorded after a Kick \nnor a Handball with a same player in a same team!',
          isError: true,
        );
        return;
      }
    }

    final now = DateTime.now();
    final difference = now.difference(_startTime!);
    final timeString =
        '${(difference.inMinutes % 60).toString().padLeft(2, '0')}:${(difference.inSeconds % 60).toString().padLeft(2, '0')}';

    final action = MatchAction(
      action: actionType,
      actionTeam: _selectedTeam!,
      time: timeString,
      playerName: selectedPlayer.playerName,
      positionNumber: selectedPlayer.positionNumber,
      actionQuarter: _match.currentQuarter,
    );

    final updatedHomeTeam = _selectedTeam == 'HOME'
        ? Team(
            name: _match.home.name,
            actions: [..._match.home.actions, action],
            players: _match.home.players,
          )
        : _match.home;

    final updatedAwayTeam = _selectedTeam == 'AWAY'
        ? Team(
            name: _match.away.name,
            actions: [..._match.away.actions, action],
            players: _match.away.players,
          )
        : _match.away;

    final homeGoals = updatedHomeTeam.actions.where((a) => a.action == 'goal').length;
    final homeBehinds = updatedHomeTeam.actions.where((a) => a.action == 'behind').length;
    final awayGoals = updatedAwayTeam.actions.where((a) => a.action == 'goal').length;
    final awayBehinds = updatedAwayTeam.actions.where((a) => a.action == 'behind').length;

    final homeTotal = homeGoals * 6 + homeBehinds;
    final awayTotal = awayGoals * 6 + awayBehinds;

    final homeScore = '$homeGoals . $homeBehinds ($homeTotal)';
    final awayScore = '$awayGoals . $awayBehinds ($awayTotal)';

    final updatedMatch = _match.copyWith(
      home: updatedHomeTeam,
      away: updatedAwayTeam,
      homeScore: homeScore,
      awayScore: awayScore,
      lastAction: action,
    );

    await FirebaseFirestore.instance
        .collection('matches')
        .doc(_match.id)
        .update(updatedMatch.toMap());

    setState(() {
      _match = updatedMatch;
    });

    CustomToast.show(
      context,
      '$actionType action for ${selectedPlayer.playerName} (${selectedPlayer.positionNumber}) recorded successfully!',
    );
  }

  Player? _getSelectedPlayer() {
    if (_selectedTeam == 'HOME' && _selectedHomePlayerIndex != null) {
      return _match.home.players[_selectedHomePlayerIndex!];
    } else if (_selectedTeam == 'AWAY' && _selectedAwayPlayerIndex != null) {
      return _match.away.players[_selectedAwayPlayerIndex!];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Center(
          child: Text('Record Action'),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.medical_services),
            onPressed: _toggleInjuryStatus,
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TeamManagementScreen(
                    match: _match,
                    onMatchUpdated: (updatedMatch) {
                      setState(() {
                        _match = updatedMatch;
                      });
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
          // Match info section
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _match.home.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      _match.currentQuarter <= 3 ? 'Q${_match.currentQuarter}' : 'Final',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      _match.away.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _match.homeScore ?? '0 . 0 (0)',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: _getScoreColor(_match.homeScore, _match.awayScore),
                          ),
                    ),
                    Text(
                      _elapsedTime,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      _match.awayScore ?? '0 . 0 (0)',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: _getScoreColor(_match.awayScore, _match.homeScore),
                          ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isQuarterRunning ? _endQuarter : _startMatch,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Center(
                          child: Text(
                            _isQuarterRunning ? 'END QUARTER' : 'START QUARTER',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => StatsComparisonScreen(match: _match),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Center(
                          child: Text(
                            'VIEW STATS',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _endMatch,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Center(
                          child: Text(
                            'END MATCH',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Player selection section
          Expanded(
            child: Row(
              children: [
                // Home team players
                Expanded(
                  child: Card(
                    margin: const EdgeInsets.all(8.0),
                    child: ListView.builder(
                      itemCount: _match.home.players.length,
                      itemBuilder: (context, index) {
                        final player = _match.home.players[index];
                        final isSelected = _selectedTeam == 'HOME' && _selectedHomePlayerIndex == index;
                        return ListTile(
                          title: Text(
                            '${player.playerName} (${player.positionNumber})',
                            style: TextStyle(
                              color: player.injuryStatus ? Colors.red : null,
                            ),
                          ),
                          selected: isSelected,
                          selectedTileColor: Colors.blue.withOpacity(0.1),
                          onTap: () {
                            setState(() {
                              _selectedHomePlayerIndex = index;
                              _selectedAwayPlayerIndex = null;
                              _selectedTeam = 'HOME';
                            });
                          },
                        );
                      },
                    ),
                  ),
                ),

                // Away team players
                Expanded(
                  child: Card(
                    margin: const EdgeInsets.all(8.0),
                    child: ListView.builder(
                      itemCount: _match.away.players.length,
                      itemBuilder: (context, index) {
                        final player = _match.away.players[index];
                        final isSelected = _selectedTeam == 'AWAY' && _selectedAwayPlayerIndex == index;
                        return ListTile(
                          title: Text(
                            '${player.playerName} (${player.positionNumber})',
                            style: TextStyle(
                              color: player.injuryStatus ? Colors.red : null,
                            ),
                          ),
                          selected: isSelected,
                          selectedTileColor: Colors.blue.withOpacity(0.1),
                          onTap: () {
                            setState(() {
                              _selectedHomePlayerIndex = null;
                              _selectedAwayPlayerIndex = index;
                              _selectedTeam = 'AWAY';
                            });
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Action buttons section
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(child: _buildActionButton('KICK', () => _recordAction('kick'))),
                    const SizedBox(width: 8),
                    Expanded(child: _buildActionButton('HAND', () => _recordAction('hand'))),
                    const SizedBox(width: 8),
                    Expanded(child: _buildActionButton('MARK', () => _recordAction('mark'))),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(child: _buildActionButton('TACKLE', () => _recordAction('tackle'))),
                    const SizedBox(width: 8),
                    Expanded(child: _buildActionButton('GOAL', () => _recordAction('goal'))),
                    const SizedBox(width: 8),
                    Expanded(child: _buildActionButton('BEHIND', () => _recordAction('behind'))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(String label, VoidCallback onPressed) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Color _getScoreColor(String? score1, String? score2) {
    if (score1 == null || score2 == null) return Colors.black;
    
    final score1Total = int.parse(score1.split('(')[1].split(')')[0]);
    final score2Total = int.parse(score2.split('(')[1].split(')')[0]);
    
    if (score1Total > score2Total) return Colors.green;
    if (score1Total < score2Total) return Colors.red;
    return Colors.black;
  }
} 