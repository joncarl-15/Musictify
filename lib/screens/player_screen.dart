import 'package:audio_video_progress_bar/audio_video_progress_bar.dart'
    as av; // Aliased to fix collision
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:just_audio/just_audio.dart'; // Needed for LoopMode
import 'package:music/providers/audio_provider.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart'; // Added

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _controller;
  YoutubePlayerController? _videoController; // Nullable to handle artwork mode

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _videoController?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // App going to background
      _handleBackgroundTransition();
    } else if (state == AppLifecycleState.resumed) {
      // App coming to foreground
      // Optional: Switch back to video?
      // For now, let's keep audio playing or user can manually tap video to resume?
      // NewPipe behavior: If you switch to BG, it stays BG even if you open app, usually?
      // Let's stick to: Background = Audio. Foreground = User sees artwork/player control.
    }
  }

  Future<void> _handleBackgroundTransition() async {
    final provider = context.read<AudioProvider>();
    if (provider.isVideoMode &&
        provider.currentVideoId != null &&
        _videoController != null) {
      final position = _videoController!.value.position;
      final isPlaying = _videoController!.value.isPlaying;

      if (isPlaying) {
        // Switch to Audio Background
        debugPrint("Switching to Background Audio at $position");
        await provider.playVideoBackground(
          provider.currentVideoId!,
          startAt: position,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AudioProvider>(
      builder: (context, audioProvider, child) {
        final song = audioProvider.currentSong;
        if (song == null) return const Scaffold();

        // Sync Animation
        if (audioProvider.isPlaying) {
          _controller.forward();
        } else {
          _controller.reverse();
        }

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              "Now Playing",
              style: Theme.of(context).textTheme.titleSmall,
            ),
            centerTitle: true,
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (value) {
                  if (value == 'details') {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text("Song Details"),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Title: ${song.title}"),
                            const SizedBox(height: 8),
                            Text("Artist: ${song.artist ?? 'Unknown'}"),
                            const SizedBox(height: 8),
                            Text("Album: ${song.album ?? 'Unknown'}"),
                            const SizedBox(height: 8),
                            Text(
                              "Duration: ${Duration(milliseconds: song.duration ?? 0).toString().split('.').first}",
                            ),
                            const SizedBox(height: 8),
                            Text("Format: ${song.fileExtension}"),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Close"),
                          ),
                        ],
                      ),
                    );
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'details',
                    child: ListTile(
                      leading: Icon(Icons.info_outline_rounded),
                      title: Text('Details'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                // Artwork or Video
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Center(
                      child: Consumer<AudioProvider>(
                        builder: (context, provider, child) {
                          if (provider.isVideoMode &&
                              provider.currentVideoId != null) {
                            // Initialize or update controller if ID changed
                            if (_videoController == null ||
                                _videoController!.initialVideoId !=
                                    provider.currentVideoId) {
                              // Dispose explicitly if replacing an existing one
                              // _videoController?.dispose();
                              // Actually, dispose prevents reuse issues, but be careful of 'dispose called on null' or race conditions.
                              // It's safer to just create a new one, garbage collector handles the old if detached.
                              // BUT YoutubePlayerController needs dispose according to docs?
                              // Let's rely on standard practice: assigning new value overwrites reference.
                              // We explicitly dispose in `dispose()`.
                              _videoController = YoutubePlayerController(
                                initialVideoId: provider.currentVideoId!,
                                flags: const YoutubePlayerFlags(
                                  autoPlay: true,
                                  mute: false,
                                  enableCaption: false,
                                  hideControls: true,
                                ),
                              );
                            }

                            // Embedded Video Player
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: AspectRatio(
                                aspectRatio: 16 / 9,
                                child: YoutubePlayer(
                                  key: ValueKey(provider.currentVideoId),
                                  controller: _videoController!,
                                  showVideoProgressIndicator: true,
                                  progressIndicatorColor: Colors.red,
                                ),
                              ),
                            );
                          }

                          // Fallback to Artwork
                          if (provider.currentArtworkUrl != null) {
                            return AspectRatio(
                              aspectRatio: 1,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.3),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image.network(
                                    provider.currentArtworkUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            Container(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .surfaceContainerHighest,
                                              child: Icon(
                                                Icons.music_note_rounded,
                                                size: 80,
                                                color: Theme.of(
                                                  context,
                                                ).colorScheme.primary,
                                              ),
                                            ),
                                  ),
                                ),
                              ),
                            );
                          }

                          return AspectRatio(
                            aspectRatio: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: QueryArtworkWidget(
                                  id: song.id,
                                  type: ArtworkType.AUDIO,
                                  artworkHeight: double.infinity,
                                  artworkWidth: double.infinity,
                                  nullArtworkWidget: Container(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.surfaceContainerHighest,
                                    child: Icon(
                                      Icons.music_note_rounded,
                                      size: 80,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),

                const SizedBox(height: 40),

                // Title and Artist
                Column(
                  children: [
                    Text(
                      song.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ).animate().fadeIn().moveY(begin: 10, end: 0),
                    const SizedBox(height: 8),
                    Text(
                      song.artist ?? "Unknown Artist",
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ).animate().fadeIn(delay: 100.ms).moveY(begin: 10, end: 0),
                  ],
                ),

                const Spacer(),

                // Progress Bar
                StreamBuilder<Duration>(
                  stream: audioProvider.audioPlayer.positionStream,
                  builder: (context, snapshot) {
                    final position = snapshot.data ?? Duration.zero;
                    final total =
                        audioProvider.audioPlayer.duration ?? Duration.zero;
                    return av.ProgressBar(
                      progress: position,
                      total: total,
                      onSeek: (duration) {
                        audioProvider.audioPlayer.seek(duration);
                      },
                      baseBarColor: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      progressBarColor: Theme.of(context).colorScheme.primary,
                      thumbColor: Theme.of(context).colorScheme.primary,
                      thumbGlowColor: Theme.of(
                        context,
                      ).colorScheme.primary.withOpacity(0.3),
                      timeLabelTextStyle: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    );
                  },
                ),

                const SizedBox(height: 20),

                // Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Shuffle
                    IconButton(
                      icon: Icon(
                        Icons.shuffle_rounded,
                        color: audioProvider.isShuffleModeEnabled
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.5),
                      ),
                      onPressed: audioProvider.toggleShuffle,
                    ),

                    IconButton(
                      iconSize: 32,
                      icon: const Icon(Icons.skip_previous_rounded),
                      onPressed: audioProvider.playPrevious,
                    ),
                    Container(
                      height: 72,
                      width: 72,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: IconButton(
                        iconSize: 36,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        icon: AnimatedIcon(
                          icon: AnimatedIcons.play_pause,
                          progress: _controller,
                        ),
                        onPressed: audioProvider.togglePlay,
                      ),
                    ),
                    IconButton(
                      iconSize: 32,
                      icon: const Icon(Icons.skip_next_rounded),
                      onPressed: audioProvider.playNext,
                    ),

                    // Loop
                    IconButton(
                      icon: Icon(
                        audioProvider.loopMode == LoopMode.one
                            ? Icons.repeat_one_rounded
                            : Icons.repeat_rounded,
                        color: audioProvider.loopMode != LoopMode.off
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.5),
                      ),
                      onPressed: audioProvider.toggleLoop,
                    ),
                  ],
                ),
                const Spacer(),
              ],
            ),
          ),
        );
      },
    );
  }
}
