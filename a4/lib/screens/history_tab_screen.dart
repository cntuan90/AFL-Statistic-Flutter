import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../models/match.dart';
import '../providers/match_provider.dart';
import 'stats_comparison_screen.dart';

class HistoryTabScreen extends StatelessWidget {
  const HistoryTabScreen({super.key});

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

        return ListView.builder(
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

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                title: Text(
                  '${match.home.name} vs ${match.away.name}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_formatDate(match.date)),
                    Text(
                      '$homeGoals.$homeBehinds ($homeTotal) - $awayGoals.$awayBehinds ($awayTotal)',
                      style: TextStyle(
                        color: isHomeWinner ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => StatsComparisonScreen(match: match),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
} 