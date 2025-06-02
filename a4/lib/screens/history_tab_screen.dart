import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/match.dart';
import '../providers/match_provider.dart';
import 'stats_comparison_screen.dart';

class HistoryTabScreen extends StatelessWidget {
  const HistoryTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MatchProvider>(
      builder: (context, matchProvider, child) {
        if (matchProvider.loading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final completedMatches = matchProvider.matches
            .where((match) => match.status == 'Ended')
            .toList();

        if (completedMatches.isEmpty) {
          return const Center(
            child: Text(
              'No completed matches found',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }

        return Column(
          children: [
            // Share button
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton.icon(
                onPressed: () => _shareMatches(context, completedMatches),
                icon: const Icon(Icons.share),
                label: const Text('Share Match History'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
            ),

            // Matches list
            Expanded(
              child: ListView.builder(
                itemCount: completedMatches.length,
                itemBuilder: (context, index) {
                  final match = completedMatches[index];
                  final homeGoals = match.home.actions.where((a) => a.action == 'goal').length;
                  final homeBehinds = match.home.actions.where((a) => a.action == 'behind').length;
                  final awayGoals = match.away.actions.where((a) => a.action == 'goal').length;
                  final awayBehinds = match.away.actions.where((a) => a.action == 'behind').length;

                  final homeTotal = homeGoals * 6 + homeBehinds;
                  final awayTotal = awayGoals * 6 + awayBehinds;

                  final isHomeWinner = homeTotal > awayTotal;
                  final isDraw = homeTotal == awayTotal;

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    elevation: 2,
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => StatsComparisonScreen(match: match),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Teams and date row
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${match.home.name} vs ${match.away.name}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Text(
                                  _formatDate(match.date),
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Score row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '$homeGoals.$homeBehinds ($homeTotal)',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: isDraw
                                          ? Colors.black
                                          : isHomeWinner
                                              ? Colors.green
                                              : Colors.red,
                                    ),
                                  ),
                                ),
                                const Text(
                                  'vs',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    '$awayGoals.$awayBehinds ($awayTotal)',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: isDraw
                                          ? Colors.black
                                          : !isHomeWinner
                                              ? Colors.green
                                              : Colors.red,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _shareMatches(BuildContext context, List<Match> matches) {
    final shareText = StringBuffer('Match History Summary\n\n');

    for (final match in matches) {
      final homeGoals = match.home.actions.where((a) => a.action == 'goal').length;
      final homeBehinds = match.home.actions.where((a) => a.action == 'behind').length;
      final awayGoals = match.away.actions.where((a) => a.action == 'goal').length;
      final awayBehinds = match.away.actions.where((a) => a.action == 'behind').length;

      final homeTotal = homeGoals * 6 + homeBehinds;
      final awayTotal = awayGoals * 6 + awayBehinds;

      shareText.writeln('Match: ${match.home.name} vs ${match.away.name}');
      shareText.writeln('Date: ${_formatDate(match.date)}');
      shareText.writeln('Score: $homeGoals.$homeBehinds ($homeTotal) - $awayGoals.$awayBehinds ($awayTotal)');
      shareText.writeln();
    }

    Share.share(shareText.toString());
  }
} 