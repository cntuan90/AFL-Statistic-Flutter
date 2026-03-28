import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/match.dart';
import '../models/player.dart';
import '../providers/match_provider.dart';
import 'player_image_screen.dart';

class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  Match? _selectedMatch;
  String _selectedTeam = 'All Teams';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Consumer<MatchProvider>(
      builder: (context, matchProvider, child) {
        final completedMatches = matchProvider.matches
            .where((match) => match.status == 'Ended')
            .toList();

        if (completedMatches.isEmpty) {
          return const Center(
            child: Text('No completed matches found'),
          );
        }

        // Set initial selected match if not set
        if (_selectedMatch == null && completedMatches.isNotEmpty) {
          _selectedMatch = completedMatches.first;
        }

        return Column(
          children: [
            // Match picker
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: DropdownButtonFormField<Match>(
                value: _selectedMatch,
                decoration: const InputDecoration(
                  labelText: 'Select Match',
                  border: OutlineInputBorder(),
                ),
                items: completedMatches.map((match) {
                  return DropdownMenuItem(
                    value: match,
                    child: Text('${match.home.name} vs ${match.away.name}'),
                  );
                }).toList(),
                onChanged: (Match? match) {
                  setState(() {
                    _selectedMatch = match;
                  });
                },
              ),
            ),

            // Team filter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment<String>(
                    value: 'All Teams',
                    label: Text('All Teams'),
                  ),
                  ButtonSegment<String>(
                    value: 'Home',
                    label: Text('Home'),
                  ),
                  ButtonSegment<String>(
                    value: 'Away',
                    label: Text('Away'),
                  ),
                ],
                selected: {_selectedTeam},
                onSelectionChanged: (Set<String> newSelection) {
                  setState(() {
                    _selectedTeam = newSelection.first;
                  });
                },
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search player...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),

            // Timeline header
            Container(
              color: Colors.grey[200],
              padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
              child: const Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: Text('#', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text('Time', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text('Q', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text('Player', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text('Team', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text('Action', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

            // Timeline list
            Expanded(
              child: _selectedMatch == null
                  ? const Center(child: Text('Select a match'))
                  : ListView.builder(
                      itemCount: _getFilteredActions().length,
                      itemBuilder: (context, index) {
                        final action = _getFilteredActions()[index];
                        final isHomeTeam = action.actionTeam == 'HOME';
                        final teamName = isHomeTeam
                            ? _selectedMatch!.home.name
                            : _selectedMatch!.away.name;

                        // Find the player
                        final player = isHomeTeam
                            ? _selectedMatch!.home.players
                                .firstWhere((p) => p.playerName == action.playerName)
                            : _selectedMatch!.away.players
                                .firstWhere((p) => p.playerName == action.playerName);

                        return InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PlayerImageScreen(
                                  player: player,
                                  title: player.playerName,
                                ),
                              ),
                            );
                          },
                          child: ListTile(
                            dense: true,
                            title: Row(
                              children: [
                                Expanded(
                                  flex: 1,
                                  child: Text('${index + 1}'),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(action.time),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text('Q${action.actionQuarter}'),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(action.playerName),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(teamName),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(action.action),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  List<MatchAction> _getFilteredActions() {
    if (_selectedMatch == null) return [];

    var actions = [..._selectedMatch!.home.actions, ..._selectedMatch!.away.actions];

    // Filter by team
    if (_selectedTeam != 'All Teams') {
      actions = actions.where((action) {
        return _selectedTeam == 'Home'
            ? action.actionTeam == 'HOME'
            : action.actionTeam == 'AWAY';
      }).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      actions = actions.where((action) {
        return action.playerName
            .toLowerCase()
            .contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Sort by time
    actions.sort((a, b) {
      // Compare quarters first
      if (a.actionQuarter != b.actionQuarter) {
        return a.actionQuarter.compareTo(b.actionQuarter);
      }
      
      // Then compare times
      final timeA = a.time.split(':').map(int.parse).toList();
      final timeB = b.time.split(':').map(int.parse).toList();
      
      // Handle both MM:SS and HH:MM:SS formats
      if (timeA.length == 2 && timeB.length == 2) {
        // Both are MM:SS format
        if (timeA[0] != timeB[0]) return timeA[0].compareTo(timeB[0]);
        return timeA[1].compareTo(timeB[1]);
      } else if (timeA.length == 3 && timeB.length == 3) {
        // Both are HH:MM:SS format
        if (timeA[0] != timeB[0]) return timeA[0].compareTo(timeB[0]);
        if (timeA[1] != timeB[1]) return timeA[1].compareTo(timeB[1]);
        return timeA[2].compareTo(timeB[2]);
      } else {
        // Different formats, convert to seconds for comparison
        final secondsA = timeA.length == 2 
            ? timeA[0] * 60 + timeA[1]  // MM:SS to seconds
            : timeA[0] * 3600 + timeA[1] * 60 + timeA[2];  // HH:MM:SS to seconds
        final secondsB = timeB.length == 2
            ? timeB[0] * 60 + timeB[1]  // MM:SS to seconds
            : timeB[0] * 3600 + timeB[1] * 60 + timeB[2];  // HH:MM:SS to seconds
        return secondsA.compareTo(secondsB);
      }
    });

    return actions;
  }
} 