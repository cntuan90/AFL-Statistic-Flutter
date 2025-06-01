import 'package:flutter/material.dart';
import '../models/match.dart';

class StatsComparisonScreen extends StatefulWidget {
  final Match match;

  const StatsComparisonScreen({Key? key, required this.match}) : super(key: key);

  @override
  State<StatsComparisonScreen> createState() => _StatsComparisonScreenState();
}

class _StatsComparisonScreenState extends State<StatsComparisonScreen> {
  bool _isQuarterView = false;
  bool _isWholeTeam = true;
  String _selectedQuarter = 'All';
  int? _selectedHomePlayerIndex;
  int? _selectedAwayPlayerIndex;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stats Comparison'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Match info card
              // Card(
              //   child: Padding(
              //     padding: const EdgeInsets.all(16.0),
              //     child: Column(
              //       children: [
              //         Row(
              //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //           children: [
              //             Text(
              //               widget.match.home.name,
              //               style: Theme.of(context).textTheme.titleLarge,
              //             ),
              //             Text(
              //               widget.match.away.name,
              //               style: Theme.of(context).textTheme.titleLarge,
              //             ),
              //           ],
              //         ),
              //         const SizedBox(height: 8),
              //         Row(
              //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //           children: [
              //             Text(
              //               widget.match.homeScore ?? '0 . 0 (0)',
              //               style: Theme.of(context).textTheme.titleMedium,
              //             ),
              //             Text(
              //               widget.match.awayScore ?? '0 . 0 (0)',
              //               style: Theme.of(context).textTheme.titleMedium,
              //             ),
              //           ],
              //         ),
              //       ],
              //     ),
              //   ),
              // ),

              // Quarter selector
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<String>(value: 'All', label: Text('All')),
                  ButtonSegment<String>(value: 'Q1', label: Text('Q1')),
                  ButtonSegment<String>(value: 'Q2', label: Text('Q2')),
                  ButtonSegment<String>(value: 'Q3', label: Text('Q3')),
                  ButtonSegment<String>(value: 'Final', label: Text('Final')),
                ],
                selected: {_selectedQuarter},
                onSelectionChanged: (Set<String> newSelection) {
                  setState(() {
                    _selectedQuarter = newSelection.first;
                  });
                },
                // style: ButtonStyle(
                //   backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                //     if (states.contains(MaterialState.selected)) {
                //       return Theme.of(context).colorScheme.primary.withOpacity(0.1);
                //     }
                //     return Colors.transparent;
                //   }),
                //   side: MaterialStateProperty.all(
                //     BorderSide(color: Theme.of(context).colorScheme.primary),
                //   ),
                //   foregroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                //     if (states.contains(MaterialState.selected)) {
                //       return Theme.of(context).colorScheme.primary;
                //     }
                //     return Colors.black;
                //   }),
                // ),
              ),
              const SizedBox(height: 8),

              // View type switches
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Switch(
                        value: _isQuarterView,
                        onChanged: (value) {
                          setState(() {
                            _isQuarterView = value;
                          });
                        },
                      ),
                      Text(_isQuarterView ? 'Quarter View' : 'Action View'),
                    ],
                  ),
                  Row(
                    children: [
                      Text(_isWholeTeam ? 'Whole Team' : 'Individual Players'),
                      Switch(
                        value: _isWholeTeam,
                        onChanged: (value) {
                          setState(() {
                            _isWholeTeam = value;
                            if (_isWholeTeam) {
                              _selectedHomePlayerIndex = null;
                              _selectedAwayPlayerIndex = null;
                            }
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Stats comparison card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: _isQuarterView
                        ? [
                            _buildStatRow(
                              'Q1',
                              _formatScore(_calculateQuarterScore(widget.match.home.actions, 1)),
                              _formatScore(_calculateQuarterScore(widget.match.away.actions, 1)),
                            ),
                            const Divider(),
                            _buildStatRow(
                              'Q2',
                              _formatScore(_calculateQuarterScore(widget.match.home.actions, 2)),
                              _formatScore(_calculateQuarterScore(widget.match.away.actions, 2)),
                            ),
                            const Divider(),
                            _buildStatRow(
                              'Q3',
                              _formatScore(_calculateQuarterScore(widget.match.home.actions, 3)),
                              _formatScore(_calculateQuarterScore(widget.match.away.actions, 3)),
                            ),
                            const Divider(),
                            _buildStatRow(
                              'Final',
                              _formatScore(_calculateQuarterScore(widget.match.home.actions, 4)),
                              _formatScore(_calculateQuarterScore(widget.match.away.actions, 4)),
                            ),
                          ]
                        : [
                            _buildStatRow(
                              'Disposals',
                              _calculateHomeDisposals(),
                              _calculateAwayDisposals(),
                            ),
                            const Divider(),
                            _buildStatRow(
                              'Marks',
                              _calculateHomeMarks(),
                              _calculateAwayMarks(),
                            ),
                            const Divider(),
                            _buildStatRow(
                              'Tackles',
                              _calculateHomeTackles(),
                              _calculateAwayTackles(),
                            ),
                            const Divider(),
                            _buildStatRow(
                              'Score',
                              _formatScore(_calculateHomeScore()),
                              _formatScore(_calculateAwayScore()),
                            ),
                          ],
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Player selection tables
              if (!_isWholeTeam) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Card(
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                widget.match.home.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            SizedBox(
                              height: 320,
                              child: ListView.builder(
                                itemCount: widget.match.home.players.length,
                                itemBuilder: (context, index) {
                                  final player = widget.match.home.players[index];
                                  final isSelected = _selectedHomePlayerIndex == index;
                                  return ListTile(
                                    dense: true,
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
                                        if (_selectedAwayPlayerIndex == null) {
                                          _selectedAwayPlayerIndex = 0;
                                        }
                                      });
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Card(
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                widget.match.away.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            SizedBox(
                              height: 320,
                              child: ListView.builder(
                                itemCount: widget.match.away.players.length,
                                itemBuilder: (context, index) {
                                  final player = widget.match.away.players[index];
                                  final isSelected = _selectedAwayPlayerIndex == index;
                                  return ListTile(
                                    dense: true,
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
                                        _selectedAwayPlayerIndex = index;
                                        if (_selectedHomePlayerIndex == null) {
                                          _selectedHomePlayerIndex = 0;
                                        }
                                      });
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, dynamic homeValue, dynamic awayValue) {
    // For quarter view in player comparison mode, ensure we're comparing the same quarter
    if (_isQuarterView && !_isWholeTeam) {
      final homeTotal = homeValue is String ? 
          int.parse(homeValue.split('(')[1].split(')')[0]) : 
          (homeValue as Map<String, int>)['total'] ?? 0;
      final awayTotal = awayValue is String ? 
          int.parse(awayValue.split('(')[1].split(')')[0]) : 
          (awayValue as Map<String, int>)['total'] ?? 0;
      
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                homeValue.toString(),
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: homeTotal > awayTotal ? Colors.green : 
                         homeTotal < awayTotal ? Colors.red : Colors.black,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(
              child: Text(
                awayValue.toString(),
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: awayTotal > homeTotal ? Colors.green : 
                         awayTotal < homeTotal ? Colors.red : Colors.black,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Default comparison for other cases
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              homeValue.toString(),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: _getStatColor(homeValue, awayValue),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(
              awayValue.toString(),
              textAlign: TextAlign.left,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: _getStatColor(awayValue, homeValue),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatColor(dynamic value1, dynamic value2) {
    if (value1 is String && value1.contains('(')) {
      // For scores
      final total1 = int.parse(value1.split('(')[1].split(')')[0]);
      final total2 = int.parse(value2.split('(')[1].split(')')[0]);
      if (total1 > total2) return Colors.green;
      if (total1 < total2) return Colors.red;
    } else {
      // For other stats
      final num1 = value1 is int ? value1 : int.tryParse(value1.toString()) ?? 0;
      final num2 = value2 is int ? value2 : int.tryParse(value2.toString()) ?? 0;
      if (num1 > num2) return Colors.green;
      if (num1 < num2) return Colors.red;
    }
    return Colors.black;
  }

  String _formatScore(Map<String, int> score) {
    return '${score['goals']} . ${score['behinds']} (${score['total']})';
  }

  Map<String, int> _calculateQuarterScore(List<MatchAction> actions, int quarter) {
    // For quarter view, calculate cumulative scores up to the specified quarter
    if (_isQuarterView) {
      int goals = 0;
      int behinds = 0;
      
      // Filter actions based on selected quarter and player if needed
      var filteredActions = actions;
      if (_selectedQuarter != 'All') {
        final selectedQuarter = _selectedQuarter == 'Final' ? 4 : int.parse(_selectedQuarter.substring(1));
        filteredActions = actions.where((action) => action.actionQuarter <= selectedQuarter).toList();
      }

      // If comparing individual players, filter actions for the specific player
      if (!_isWholeTeam) {
        if (_selectedHomePlayerIndex != null && _selectedAwayPlayerIndex != null) {
          final player = actions.first.actionTeam == 'HOME' 
              ? widget.match.home.players[_selectedHomePlayerIndex!]
              : widget.match.away.players[_selectedAwayPlayerIndex!];
          filteredActions = filteredActions.where((action) => 
              action.positionNumber == player.positionNumber && 
              action.actionTeam == (actions.first.actionTeam == 'HOME' ? 'HOME' : 'AWAY')).toList();
        }
      }

      // Calculate cumulative scores up to the current quarter being displayed
      for (int q = 1; q <= quarter; q++) {
        final quarterActions = filteredActions.where((action) => action.actionQuarter == q).toList();
        goals += quarterActions.where((action) => action.action == 'goal').length;
        behinds += quarterActions.where((action) => action.action == 'behind').length;
      }
      return {
        'goals': goals,
        'behinds': behinds,
        'total': goals * 6 + behinds,
      };
    } else {
      // For action view, filter by selected quarter if specified
      final quarterActions = _selectedQuarter == 'All' 
          ? actions 
          : actions.where((action) => action.actionQuarter == quarter).toList();
      final goals = quarterActions.where((action) => action.action == 'goal').length;
      final behinds = quarterActions.where((action) => action.action == 'behind').length;
      return {
        'goals': goals,
        'behinds': behinds,
        'total': goals * 6 + behinds,
      };
    }
  }

  List<MatchAction> _getFilteredActions(List<MatchAction> actions, {bool isHomeTeam = true}) {
    var filteredActions = actions;

    // Filter by quarter if needed
    if (_selectedQuarter != 'All') {
      final quarter = _selectedQuarter == 'Final' ? 4 : int.parse(_selectedQuarter.substring(1));
      if (_isQuarterView) {
        // In quarter view, include all actions up to the selected quarter
        filteredActions = filteredActions.where((action) => action.actionQuarter <= quarter).toList();
      } else {
        // In action view, only include actions from the selected quarter
        filteredActions = filteredActions.where((action) => action.actionQuarter == quarter).toList();
      }
    }

    // Filter by selected players if not whole team
    if (!_isWholeTeam) {
      if (_selectedHomePlayerIndex != null && _selectedAwayPlayerIndex != null) {
        final player = isHomeTeam 
            ? widget.match.home.players[_selectedHomePlayerIndex!]
            : widget.match.away.players[_selectedAwayPlayerIndex!];
        // Filter actions for the specific player based on their position number and team
        filteredActions = filteredActions.where((action) => 
            action.positionNumber == player.positionNumber && 
            action.actionTeam == (isHomeTeam ? 'HOME' : 'AWAY')).toList();
      }
    }

    return filteredActions;
  }

  int _calculateHomeDisposals() {
    final actions = _getFilteredActions(widget.match.home.actions, isHomeTeam: true);
    return actions.where((action) => 
        (action.action == 'kick' || action.action == 'hand') && 
        action.actionTeam == 'HOME').length;
  }

  int _calculateAwayDisposals() {
    final actions = _getFilteredActions(widget.match.away.actions, isHomeTeam: false);
    return actions.where((action) => 
        (action.action == 'kick' || action.action == 'hand') && 
        action.actionTeam == 'AWAY').length;
  }

  int _calculateHomeMarks() {
    final actions = _getFilteredActions(widget.match.home.actions, isHomeTeam: true);
    return actions.where((action) => 
        action.action == 'mark' && 
        action.actionTeam == 'HOME').length;
  }

  int _calculateAwayMarks() {
    final actions = _getFilteredActions(widget.match.away.actions, isHomeTeam: false);
    return actions.where((action) => 
        action.action == 'mark' && 
        action.actionTeam == 'AWAY').length;
  }

  int _calculateHomeTackles() {
    final actions = _getFilteredActions(widget.match.home.actions, isHomeTeam: true);
    return actions.where((action) => 
        action.action == 'tackle' && 
        action.actionTeam == 'HOME').length;
  }

  int _calculateAwayTackles() {
    final actions = _getFilteredActions(widget.match.away.actions, isHomeTeam: false);
    return actions.where((action) => 
        action.action == 'tackle' && 
        action.actionTeam == 'AWAY').length;
  }

  Map<String, int> _calculateHomeScore() {
    final actions = _getFilteredActions(widget.match.home.actions, isHomeTeam: true);
    final goals = actions.where((action) => 
        action.action == 'goal' && 
        action.actionTeam == 'HOME').length;
    final behinds = actions.where((action) => 
        action.action == 'behind' && 
        action.actionTeam == 'HOME').length;
    return {
      'goals': goals,
      'behinds': behinds,
      'total': goals * 6 + behinds,
    };
  }

  Map<String, int> _calculateAwayScore() {
    final actions = _getFilteredActions(widget.match.away.actions, isHomeTeam: false);
    final goals = actions.where((action) => 
        action.action == 'goal' && 
        action.actionTeam == 'AWAY').length;
    final behinds = actions.where((action) => 
        action.action == 'behind' && 
        action.actionTeam == 'AWAY').length;
    return {
      'goals': goals,
      'behinds': behinds,
      'total': goals * 6 + behinds,
    };
  }
} 