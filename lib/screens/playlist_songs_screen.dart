import 'package:flutter/material.dart';
import 'package:music/providers/audio_provider.dart';
import 'package:music/providers/playlist_provider.dart';
import 'package:music/screens/player_screen.dart';
import 'package:music/widgets/mini_player.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:provider/provider.dart';

class PlaylistSongsScreen extends StatelessWidget {
  final LocalPlaylist playlist;

  const PlaylistSongsScreen({super.key, required this.playlist});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              // Option to delete playlist from here? Or just edit
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Consumer<AudioProvider>(
            builder: (context, audioProvider, child) {
              final playlistSongs = audioProvider.songs
                  .where((song) => playlist.songIds.contains(song.id))
                  .toList();

              if (playlistSongs.isEmpty) {
                return const Center(child: Text("Empty Playlist"));
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 120),
                itemCount: playlistSongs.length,
                itemBuilder: (context, index) {
                  final song = playlistSongs[index];
                  final isPlaying = audioProvider.currentSong?.id == song.id;

                  return ListTile(
                    leading: QueryArtworkWidget(
                      id: song.id,
                      type: ArtworkType.AUDIO,
                      nullArtworkWidget: const Icon(Icons.music_note),
                    ),
                    title: Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isPlaying
                            ? Theme.of(context).colorScheme.primary
                            : null,
                        fontWeight: isPlaying
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(song.artist ?? "Unknown"),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () {
                        context.read<PlaylistProvider>().removeFromPlaylist(
                          playlist.id,
                          song.id,
                        );
                      },
                    ),
                    onTap: () {
                      // Play this song.
                      // NOTE: AudioProvider currently plays from the main list.
                      // ideally we'd set a specific queue.
                      // For now, find the index in the main list and play it.
                      final mainIndex = audioProvider.songs.indexOf(song);
                      if (mainIndex != -1) {
                        audioProvider.playSong(mainIndex);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PlayerScreen(),
                          ),
                        );
                      }
                    },
                  );
                },
              );
            },
          ),
          const Positioned(bottom: 16, left: 0, right: 0, child: MiniPlayer()),
        ],
      ),
    );
  }
}
