import 'package:flutter/material.dart';
import 'package:music/providers/online_provider.dart';
import 'package:music/providers/audio_provider.dart';
import 'package:music/screens/player_screen.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class SongSearchDelegate extends SearchDelegate<SongModel?> {
  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear_rounded),
          onPressed: () {
            query = '';
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildList(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildList(context);
  }

  Widget _buildList(BuildContext context) {
    final audioProvider = Provider.of<AudioProvider>(context, listen: false);
    final songs = audioProvider.songs;

    final filteredSongs = songs.where((song) {
      final title = song.title.toLowerCase();
      final artist = (song.artist ?? '').toLowerCase();
      final searchLower = query.toLowerCase();
      return title.contains(searchLower) || artist.contains(searchLower);
    }).toList();

    if (filteredSongs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            const Text("No songs found"),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: filteredSongs.length,
      itemBuilder: (context, index) {
        final song = filteredSongs[index];
        return ListTile(
          leading: QueryArtworkWidget(
            id: song.id,
            type: ArtworkType.AUDIO,
            nullArtworkWidget: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.music_note,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            artworkHeight: 50,
            artworkWidth: 50,
            artworkBorder: BorderRadius.circular(12),
          ),
          title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            song.artist ?? "Unknown Artist",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () {
            final originalIndex = songs.indexOf(song);
            if (originalIndex != -1) {
              audioProvider.playSong(originalIndex);
              close(context, song);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const PlayerScreen()),
              );
            }
          },
        );
      },
    );
  }
}

class OnlineSearchDelegate extends SearchDelegate<void> {
  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear_rounded),
          onPressed: () {
            query = '';
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    if (query.isEmpty) return const SizedBox();

    // Trigger search
    try {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<OnlineProvider>().search(query);
      });
    } catch (e) {
      // Ignore if called during build
    }

    return Consumer<OnlineProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.error.isNotEmpty) {
          return Center(child: Text(provider.error));
        }
        if (provider.searchResults.isEmpty) {
          return const Center(child: Text("No results found"));
        }

        return ListView.builder(
          itemCount: provider.searchResults.length,
          itemBuilder: (context, index) {
            final Video video = provider.searchResults[index];

            return ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  video.thumbnails.mediumResUrl,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                ),
              ),
              title: Text(
                video.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(video.author),
              onTap: () async {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Loading..."),
                    duration: Duration(seconds: 1),
                  ),
                );
                final source = await provider.getAudioSource(video);
                if (source != null && context.mounted) {
                  context.read<AudioProvider>().playSource(
                    source,
                    title: video.title,
                    artist: video.author,
                    artworkUrl: video.thumbnails.mediumResUrl,
                  );
                  close(context, null);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const PlayerScreen(),
                    ),
                  );
                }
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.music_note_rounded,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          const Text("Enter a query to search YouTube"),
        ],
      ),
    );
  }
}
