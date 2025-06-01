import 'package:flutter/material.dart';
import 'history_tab_screen.dart';
import 'timeline_screen.dart';
import 'summary_screen.dart';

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
              onPressed: () {
                // TODO: Implement share functionality
              },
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
} 