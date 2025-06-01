import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../models/match.dart';
import '../providers/match_provider.dart';
import 'dart:async';
import '../models/player.dart';
import 'team_management_screen.dart';
import 'stats_comparison_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _match = widget.match;
    if (_match.matchStarted && _match.startTime != null) {
      _startTime = _match.startTime;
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
    final now = DateTime.now();
    final updatedMatch = _match.copyWith(
      startTime: now,
      matchStarted: true,
    );

    await FirebaseFirestore.instance
        .collection('matches')
        .doc(_match.id)
        .update(updatedMatch.toMap());

    setState(() {
      _match = updatedMatch;
      _startTime = now;
    });
    _startTimer();
  }

  void _endQuarter() async {
    if (_match.currentQuarter < 4) {
      final updatedMatch = _match.copyWith(
        currentQuarter: _match.currentQuarter + 1,
        startTime: DateTime.now(),
      );

      await FirebaseFirestore.instance
          .collection('matches')
          .doc(_match.id)
          .update(updatedMatch.toMap());

      setState(() {
        _match = updatedMatch;
        _startTime = DateTime.now();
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

  void _recordAction(String actionType) async {
    if (!_match.matchStarted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please start the match before recording actions')),
      );
      return;
    }

    final selectedPlayer = _getSelectedPlayer();
    if (selectedPlayer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a player to record the action')),
      );
      return;
    }

    if (selectedPlayer.injuryStatus) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${selectedPlayer.playerName} is injured, action cannot be recorded')),
      );
      return;
    }

    // Validate goal and behind actions
    if (actionType == 'goal') {
      if (_match.lastAction == null ||
          _match.lastAction!.action != 'kick' ||
          _match.lastAction!.positionNumber != selectedPlayer.positionNumber ||
          _match.lastAction!.actionTeam != _selectedTeam) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Goal can only be recorded after a Kick with a same player in a same team!')),
        );
        return;
      }
    } else if (actionType == 'behind') {
      if (_match.lastAction == null ||
          !['kick', 'hand'].contains(_match.lastAction!.action) ||
          _match.lastAction!.positionNumber != selectedPlayer.positionNumber ||
          _match.lastAction!.actionTeam != _selectedTeam) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Behind can only be recorded after a Kick or a Handball with a same player in a same team!')),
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('$actionType action for ${selectedPlayer.playerName} (${selectedPlayer.positionNumber}) recorded successfully!')),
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
        title: const Text('Record Action'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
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
          IconButton(
            icon: const Icon(Icons.medical_services),
            onPressed: () {
              // TODO: Handle injury button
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
                // const SizedBox(height: 8),
                // Row(
                //   mainAxisAlignment: MainAxisAlignment.center,
                //   children: [
                //     Text(
                //       _match.currentQuarter <= 3 ? 'Q${_match.currentQuarter}' : 'Final',
                //       style: Theme.of(context).textTheme.titleLarge,
                //     ),
                //     const SizedBox(width: 16),
                //     Text(
                //       _elapsedTime,
                //       style: Theme.of(context).textTheme.titleLarge,
                //     ),
                //   ],
                // ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _match.matchStarted ? _endQuarter : _startMatch,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16), // Optional: adjust height
                        ),
                        child: Center(
                          child: Text(
                            _match.matchStarted ? 'END QUARTER' : 'START QUARTER',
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
                          title: Text('${player.playerName} (${player.positionNumber})'),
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
                          title: Text('${player.playerName} (${player.positionNumber})'),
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
                // Row(
                //   mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                //   children: [
                //     Expanded(
                //       child: ElevatedButton(
                //         onPressed: _match.matchStarted ? _endQuarter : _startMatch,
                //         child: Text(_match.matchStarted ? 'END QUARTER' : 'START QUARTER'),
                //       ),
                //     ),
                //     const SizedBox(width: 8),
                //     Expanded(
                //       child: ElevatedButton(
                //         onPressed: () {
                //           // TODO: Navigate to stats screen
                //         },
                //         child: const Text('VIEW STATS'),
                //       ),
                //     ),
                //     const SizedBox(width: 8),
                //     Expanded(
                //       child: ElevatedButton(
                //         onPressed: _endMatch,
                //         child: const Text('END MATCH'),
                //       ),
                //     ),
                //   ],
                // ),
                // const SizedBox(height: 8),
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