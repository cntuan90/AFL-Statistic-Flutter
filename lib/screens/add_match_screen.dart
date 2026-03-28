import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/match.dart';
import '../widgets/custom_toast.dart';
import 'team_management_screen.dart';

class AddMatchScreen extends StatefulWidget {
  const AddMatchScreen({super.key});

  @override
  State<AddMatchScreen> createState() => _AddMatchScreenState();
}

class _AddMatchScreenState extends State<AddMatchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _homeTeamController = TextEditingController();
  final _awayTeamController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _homeTeamController.dispose();
    _awayTeamController.dispose();
    super.dispose();
  }

  Future<void> _saveMatch() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final homeTeamName = _homeTeamController.text.trim();
      final awayTeamName = _awayTeamController.text.trim();

      // Check if teams have the same name
      if (homeTeamName.toLowerCase() == awayTeamName.toLowerCase()) {
        CustomToast.show(
          context,
          'Home and away teams cannot have the same name',
          isError: true,
        );
        setState(() => _isLoading = false);
        return;
      }

      // Check if a match with these teams already exists
      final existingMatches = await FirebaseFirestore.instance
          .collection('matches')
          .where('status', isNotEqualTo: 'Ended')
          .get();

      for (var doc in existingMatches.docs) {
        final matchData = doc.data();
        final existingHomeTeam = matchData['home']['name'] as String;
        final existingAwayTeam = matchData['away']['name'] as String;

        if ((existingHomeTeam.toLowerCase() == homeTeamName.toLowerCase() &&
                existingAwayTeam.toLowerCase() == awayTeamName.toLowerCase()) ||
            (existingHomeTeam.toLowerCase() == awayTeamName.toLowerCase() &&
                existingAwayTeam.toLowerCase() == homeTeamName.toLowerCase())) {
          CustomToast.show(
            context,
            'A match between these teams already exists',
            isError: true,
          );
          setState(() => _isLoading = false);
          return;
        }
      }

      final matchId = DateTime.now().millisecondsSinceEpoch.toString();
      final currentDate = DateTime.now();

      // Create new match data
      final matchData = {
        'id': matchId,
        'home': {
          'name': homeTeamName,
          'actions': [],
          'players': [],
        },
        'away': {
          'name': awayTeamName,
          'actions': [],
          'players': [],
        },
        'status': 'New',
        'date': Timestamp.fromDate(currentDate),
      };

      // Add to Firestore
      await FirebaseFirestore.instance
          .collection('matches')
          .doc(matchId)
          .set(matchData);

      if (mounted) {
        CustomToast.show(context, 'Match created successfully');
        
        // Create match object for navigation
        final match = Match(
          id: matchId,
          home: Team(name: homeTeamName, actions: [], players: []),
          away: Team(name: awayTeamName, actions: [], players: []),
          status: 'New',
          date: currentDate,
        );

        // Navigate to team management screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => TeamManagementScreen(
              match: match,
              onMatchUpdated: (updatedMatch) {
                // Handle match update if needed
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        CustomToast.show(
          context,
          'Error creating match: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Match'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              // Home Team Section
              const Text(
                'Home Team',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _homeTeamController,
                decoration: const InputDecoration(
                  hintText: 'Enter home team name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter home team name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              // Away Team Section
              const Text(
                'Away Team',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _awayTeamController,
                decoration: const InputDecoration(
                  hintText: 'Enter away team name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter away team name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              // Save Button
              ElevatedButton(
                onPressed: _isLoading ? null : _saveMatch,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text(
                        'Save',
                        style: TextStyle(fontSize: 20),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 