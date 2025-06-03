import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import '../models/match.dart';
import '../models/player.dart';
import '../widgets/custom_toast.dart';

class EditPlayerScreen extends StatefulWidget {
  final Match match;
  final Player? player;
  final bool isEditMode;
  final VoidCallback? onPlayerUpdated;

  const EditPlayerScreen({
    Key? key,
    required this.match,
    this.player,
    this.isEditMode = false,
    this.onPlayerUpdated,
  }) : super(key: key);

  @override
  State<EditPlayerScreen> createState() => _EditPlayerScreenState();
}

class _EditPlayerScreenState extends State<EditPlayerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _positionController = TextEditingController();
  bool _isHomeTeam = true;
  final _db = FirebaseFirestore.instance;
  String? _imageBase64;

  @override
  void initState() {
    super.initState();
    if (widget.isEditMode && widget.player != null) {
      _nameController.text = widget.player!.playerName;
      _positionController.text = widget.player!.positionNumber.toString();
      _imageBase64 = widget.player!.image;
      // Set team based on which team the player belongs to
      _isHomeTeam = widget.match.home.players
          .any((p) => p.playerName == widget.player!.playerName);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _positionController.dispose();
    super.dispose();
  }

  Future<void> _savePlayer() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final playerName = _nameController.text.trim();
      final positionNumber = int.parse(_positionController.text.trim());

      // Check if position number already exists in the selected team
      final existingPlayers =
          _isHomeTeam ? widget.match.home.players : widget.match.away.players;

      if (widget.isEditMode) {
        // When editing, exclude the current player from the check
        if (existingPlayers.any((p) =>
            p.positionNumber == positionNumber &&
            p.positionNumber != widget.player!.positionNumber)) {
          if (mounted) {
            CustomToast.show(
              context,
              'The position number already exists!',
              isError: true,
            );
          }
          return;
        }
      } else {
        // When adding new player, check all players in the team
        if (existingPlayers.any((p) => p.positionNumber == positionNumber)) {
          if (mounted) {
            CustomToast.show(
              context,
              'The position number already exists!',
              isError: true,
            );
          }
          return;
        }
      }

      // Check if player name already exists in the selected team
      if (widget.isEditMode) {
        // When editing, exclude the current player from the check
        if (existingPlayers.any((p) =>
            p.playerName == playerName &&
            p.playerName != widget.player!.playerName)) {
          if (mounted) {
            CustomToast.show(
              context,
              'A player with this name already exists in the team',
              isError: true,
            );
          }
          return;
        }
      } else {
        // When adding new player, check all players in the team
        if (existingPlayers.any((p) => p.playerName == playerName)) {
          if (mounted) {
            CustomToast.show(
              context,
              'A player with this name already exists in the team',
              isError: true,
            );
          }
          return;
        }
      }

      final newPlayer = Player(
        playerName: playerName,
        positionNumber: positionNumber,
        injuryStatus: widget.isEditMode ? widget.player!.injuryStatus : false,
        image: _imageBase64 ?? '',
      );

      final updatedHomeTeam = _isHomeTeam
          ? widget.match.home.copyWith(
              players: widget.isEditMode
                  ? widget.match.home.players
                      .map((p) => p.playerName == widget.player!.playerName
                          ? newPlayer
                          : p)
                      .toList()
                  : [...widget.match.home.players, newPlayer],
            )
          : widget.match.home;

      final updatedAwayTeam = !_isHomeTeam
          ? widget.match.away.copyWith(
              players: widget.isEditMode
                  ? widget.match.away.players
                      .map((p) => p.playerName == widget.player!.playerName
                          ? newPlayer
                          : p)
                      .toList()
                  : [...widget.match.away.players, newPlayer],
            )
          : widget.match.away;

      final updatedMatch = widget.match.copyWith(
        home: updatedHomeTeam,
        away: updatedAwayTeam,
      );

      await _db
          .collection('matches')
          .doc(widget.match.id)
          .update(updatedMatch.toMap());

      if (mounted) {
        CustomToast.show(
          context,
          '${widget.isEditMode ? 'Updated' : 'Added'} player successfully',
        );
        widget.onPlayerUpdated?.call();
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        CustomToast.show(
          context,
          'Error saving player: $e',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Edit Player' : 'Add Player'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Player Image (temporarily disabled)
              Center(
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey[200],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.person,
                      size: 80,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Team Selection
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment<bool>(
                    value: true,
                    label: Text(widget.match.home.name),
                  ),
                  ButtonSegment<bool>(
                    value: false,
                    label: Text(widget.match.away.name),
                  ),
                ],
                selected: {_isHomeTeam},
                onSelectionChanged: (Set<bool> newSelection) {
                  setState(() {
                    _isHomeTeam = newSelection.first;
                  });
                },
              ),
              const SizedBox(height: 24),
              // Player Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Player Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a player name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Position Number
              TextFormField(
                controller: _positionController,
                decoration: const InputDecoration(
                  labelText: 'Position Number',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a position number';
                  }
                  if (int.tryParse(value.trim()) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              // Save Button
              ElevatedButton(
                onPressed: _savePlayer,
                child: Text(widget.isEditMode ? 'Update Player' : 'Add Player'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
