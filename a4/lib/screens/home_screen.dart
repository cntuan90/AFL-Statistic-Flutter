import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/match_provider.dart';
import '../models/match.dart';
import 'add_match_screen.dart';
import 'record_action_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AFL Matches'),
        leading: IconButton(
          icon: const Icon(Icons.history),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const HistoryScreen()),
            );
          },
        ),
      ),
      body: Consumer<MatchProvider>(
        builder: (context, matchProvider, child) {
          if (matchProvider.loading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // Filter out ended matches
          final activeMatches = matchProvider.matches
              .where((match) => match.status != 'Ended')
              .toList();

          if (activeMatches.isEmpty) {
            return const Center(
              child: Text('No active matches found'),
            );
          }

          return ListView.builder(
            itemCount: activeMatches.length,
            itemBuilder: (context, index) {
              final match = activeMatches[index];
              return Dismissible(
                key: Key(match.id),
                direction: DismissDirection.none, 
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text('${match.home.name} vs ${match.away.name}'),
                    subtitle: Text(
                      '${match.status} - ${_formatDate(match.date)}',
                      style: TextStyle(
                        color: match.status == 'In Progress'
                            ? Colors.green
                            : Colors.grey,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RecordActionScreen(match: match),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddMatchScreen()),
              );
            },
            child: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
