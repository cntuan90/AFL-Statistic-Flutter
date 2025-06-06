import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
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
  File? _imageFile;
  final _picker = ImagePicker();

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

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _imageFile = File(image.path);
          _imageBase64 = base64Encode(bytes);
        });
      }
    } catch (e) {
      if (mounted) {
        CustomToast.show(
          context,
          'Error picking image: $e',
          isError: true,
        );
      }
    }
  }

  Widget _buildPlayerImage() {
    if (_imageFile != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          _imageFile!,
          width: 150,
          height: 150,
          fit: BoxFit.cover,
        ),
      );
    } else if (_imageBase64 != null && _imageBase64!.isNotEmpty) {
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            base64Decode(_imageBase64!),
            width: 150,
            height: 150,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              print('Error loading image: $error');
              return const Center(
                child: Icon(
                  Icons.error_outline,
                  size: 40,
                  color: Colors.red,
                ),
              );
            },
          ),
        );
      } catch (e) {
        print('Error decoding base64 image: $e');
        return const Center(
          child: Icon(
            Icons.error_outline,
            size: 40,
            color: Colors.red,
          ),
        );
      }
    } else {
      return const Center(
        child: Icon(
          Icons.add_photo_alternate,
          size: 40,
          color: Colors.grey,
        ),
      );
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
              // Player Image
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.grey[200],
                    ),
                    child: _buildPlayerImage(),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Tap to select photo',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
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
                      enabled: widget.isEditMode ? false : true,
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text(widget.match.away.name),
                      enabled: widget.isEditMode ? false : true,
                    ),
                  ],
                  selected: {_isHomeTeam},
                  onSelectionChanged: (Set<bool> newSelection) {
                    setState(() {
                      _isHomeTeam = newSelection.first;
                    });
                  },
                ),
              if (!widget.isEditMode) const SizedBox(height: 24),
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
                  final number = int.tryParse(value);
                  if (number == null) {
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
