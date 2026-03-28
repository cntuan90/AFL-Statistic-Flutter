import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/match.dart';
import '../models/player.dart';
import '../providers/match_provider.dart';
import 'player_image_screen.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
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

            // Summary header
            Container(
              color: Colors.grey[200],
              padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
              child: const Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text('Player', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text('Team', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text('Goals', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text('Behinds', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text('Kicks', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text('Hands', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text('Marks', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text('Tackles', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

            // Summary list
            Expanded(
              child: _selectedMatch == null
                  ? const Center(child: Text('Select a match'))
                  : ListView.builder(
                      itemCount: _getFilteredPlayers().length,
                      itemBuilder: (context, index) {
                        final player = _getFilteredPlayers()[index];
                        final stats = _getPlayerStats(player);
                        final isHomeTeam = _selectedMatch!.home.players
                            .any((p) => p.playerName == player.playerName);
                        final teamName = isHomeTeam
                            ? _selectedMatch!.home.name
                            : _selectedMatch!.away.name;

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
                                  flex: 3,
                                  child: Text(player.playerName),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(teamName),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text('${stats['goals']}'),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text('${stats['behinds']}'),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text('${stats['kicks']}'),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text('${stats['hands']}'),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text('${stats['marks']}'),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text('${stats['tackles']}'),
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

  List<Player> _getFilteredPlayers() {
    if (_selectedMatch == null) return [];

    var players = [..._selectedMatch!.home.players, ..._selectedMatch!.away.players];

    // Filter by team
    if (_selectedTeam != 'All Teams') {
      players = players.where((player) {
        final isHomeTeam = _selectedMatch!.home.players
            .any((p) => p.playerName == player.playerName);
        return _selectedTeam == 'Home' ? isHomeTeam : !isHomeTeam;
      }).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      players = players.where((player) {
        return player.playerName
            .toLowerCase()
            .contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Sort by player name
    players.sort((a, b) => a.playerName.compareTo(b.playerName));

    return players;
  }

  Map<String, int> _getPlayerStats(Player player) {
    if (_selectedMatch == null) return {};

    final isHomeTeam = _selectedMatch!.home.players
        .any((p) => p.playerName == player.playerName);
    final actions = isHomeTeam
        ? _selectedMatch!.home.actions
        : _selectedMatch!.away.actions;

    final playerActions = actions
        .where((action) => action.playerName == player.playerName)
        .toList();

    return {
      'goals': playerActions.where((a) => a.action == 'goal').length,
      'behinds': playerActions.where((a) => a.action == 'behind').length,
      'kicks': playerActions.where((a) => a.action == 'kick').length,
      'hands': playerActions.where((a) => a.action == 'hand').length,
      'marks': playerActions.where((a) => a.action == 'mark').length,
      'tackles': playerActions.where((a) => a.action == 'tackle').length,
    };
  }
} 