import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../models/match.dart';
import '../providers/match_provider.dart';
import 'dart:async';
import '../models/player.dart';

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
              // TODO: Navigate to team management screen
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
            padding: const EdgeInsets.all(16.0),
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
                      _match.awayScore ?? '0 . 0 (0)',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: _getScoreColor(_match.awayScore, _match.homeScore),
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _match.currentQuarter <= 3 ? 'Q${_match.currentQuarter}' : 'Final',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(width: 16),
                    Text(
                      _elapsedTime,
                      style: Theme.of(context).textTheme.titleLarge,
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
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton(
                      onPressed: _match.matchStarted ? _endQuarter : _startMatch,
                      child: Text(_match.matchStarted ? 'END QUARTER' : 'START QUARTER'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        // TODO: Navigate to stats screen
                      },
                      child: const Text('VIEW STATS'),
                    ),
                    ElevatedButton(
                      onPressed: _endMatch,
                      child: const Text('END MATCH'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionButton('KICK', () => _recordAction('kick')),
                    _buildActionButton('HAND', () => _recordAction('hand')),
                    _buildActionButton('MARK', () => _recordAction('mark')),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionButton('TACKLE', () => _recordAction('tackle')),
                    _buildActionButton('GOAL', () => _recordAction('goal')),
                    _buildActionButton('BEHIND', () => _recordAction('behind')),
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
      width: MediaQuery.of(context).size.width * 0.3,
      height: 80,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 20),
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