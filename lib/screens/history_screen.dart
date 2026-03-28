import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'history_tab_screen.dart';
import 'timeline_screen.dart';
import 'summary_screen.dart';
import '../providers/match_provider.dart';
import '../models/match.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('History'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: () => _shareMatchHistory(context),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.history),
                text: 'History',
              ),
              Tab(
                icon: Icon(Icons.timeline),
                text: 'Timeline',
              ),
              Tab(
                icon: Icon(Icons.summarize),
                text: 'Summary',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            HistoryTabScreen(),
            TimelineScreen(),
            SummaryScreen(),
          ],
        ),
      ),
    );
  }

  void _shareMatchHistory(BuildContext context) {
    final matchProvider = Provider.of<MatchProvider>(context, listen: false);
    final completedMatches = matchProvider.matches
        .where((match) => match.status == 'Ended')
        .toList();

    if (completedMatches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No completed matches to share'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final shareText = StringBuffer('Match History Summary\n\n');

    for (final match in completedMatches) {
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

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
} 