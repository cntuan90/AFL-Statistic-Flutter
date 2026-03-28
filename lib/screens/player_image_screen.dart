import 'package:flutter/material.dart';
import 'dart:convert';
import '../models/player.dart';

class PlayerImageScreen extends StatelessWidget {
  final Player player;
  final String title;

  const PlayerImageScreen({
    Key? key,
    required this.player,
    this.title = 'Player Image',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (player.image != null && player.image!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  base64Decode(player.image!),
                  width: 300,
                  height: 300,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(
                        Icons.error_outline,
                        size: 40,
                        color: Colors.red,
                      ),
                    );
                  },
                ),
              )
            else
              const Icon(
                Icons.person,
                size: 300,
                color: Colors.grey,
              ),
            const SizedBox(height: 16),
            Text(
              player.playerName,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(
              'Position: ${player.positionNumber}',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
} 