import 'package:flutter/material.dart';

class ChannelScreen extends StatelessWidget {
  final dynamic channel; // Placeholder
  const ChannelScreen({super.key, required this.channel});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Channel Disabled")),
      body: const Center(
        child: Text("Channels are not available in Spotify mode."),
      ),
    );
  }
}
