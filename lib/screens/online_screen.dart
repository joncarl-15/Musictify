import 'package:flutter/material.dart';
import 'package:music/providers/online_provider.dart';
import 'package:music/providers/audio_provider.dart';
import 'package:music/screens/player_screen.dart';
import 'package:provider/provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class OnlineScreen extends StatefulWidget {
  const OnlineScreen({super.key});

  @override
  State<OnlineScreen> createState() => _OnlineScreenState();
}

class _OnlineScreenState extends State<OnlineScreen> {
  final TextEditingController _searchController = TextEditingController();

  void _performSearch() {
    FocusScope.of(context).unfocus(); // Close keyboard
    context.read<OnlineProvider>().search(_searchController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: "Search YouTube...",
                    filled: true,
                    fillColor: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.search),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onSubmitted: (_) => _performSearch(),
                  textInputAction: TextInputAction.search,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _performSearch,
                icon: const Icon(Icons.arrow_forward_rounded),
                style: IconButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Consumer<OnlineProvider>(
            builder: (context, onlineProvider, child) {
              if (onlineProvider.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (onlineProvider.error.isNotEmpty) {
                return Center(child: Text(onlineProvider.error));
              }

              if (onlineProvider.searchResults.isEmpty) {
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
                      const Text("Search for music on YouTube"),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: onlineProvider.searchResults.length,
                padding: const EdgeInsets.only(bottom: 100),
                physics: const BouncingScrollPhysics(),
                itemBuilder: (context, index) {
                  final Video video = onlineProvider.searchResults[index];

                  return ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        video.thumbnails.mediumResUrl,
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.broken_image),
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
                      final source = await onlineProvider.getAudioSource(video);
                      if (source != null && context.mounted) {
                        context.read<AudioProvider>().playSource(
                          source,
                          title: video.title,
                          artist: video.author,
                          artworkUrl: video.thumbnails.mediumResUrl,
                        );
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const PlayerScreen(),
                          ),
                        );
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Failed to load audio stream"),
                          ),
                        );
                      }
                    },
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.download_rounded),
                          onPressed: () async {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Starting Download..."),
                              ),
                            );
                            final result = await onlineProvider.downloadSong(
                              video,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(SnackBar(content: Text(result)));
                            }
                          },
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
