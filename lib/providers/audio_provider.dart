import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart'; // Added

class AudioProvider extends ChangeNotifier {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final AudioPlayer _audioPlayer = AudioPlayer();

  List<SongModel> _songs = [];
  int? _currentIndex;
  bool _isPlaying = false;
  bool _permissionGranted = false;

  List<SongModel> get songs => _songs;
  int? get currentIndex => _currentIndex;
  bool get isPlaying => _isPlaying;
  bool get isShuffleModeEnabled => _audioPlayer.shuffleModeEnabled;
  LoopMode get loopMode => _audioPlayer.loopMode;

  bool get permissionGranted => _permissionGranted;
  AudioPlayer get audioPlayer => _audioPlayer;

  SongModel? _onlineSong;
  String? _currentVideoId;
  String? _currentArtworkUrl;

  String? get currentVideoId => _currentVideoId;
  String? get currentArtworkUrl => _currentArtworkUrl;
  bool get isVideoMode => _currentVideoId != null;

  SongModel? get currentSong =>
      _onlineSong ??
      (_currentIndex != null && _currentIndex! < _songs.length
          ? _songs[_currentIndex!]
          : null);

  Duration get currentPosition => _audioPlayer.position;
  Duration get totalDuration => _audioPlayer.duration ?? Duration.zero;

  AudioProvider() {
    _init();
  }

  void _init() async {
    await checkPermission();
    _audioPlayer.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      if (state.processingState == ProcessingState.completed) {
        // playNext(); // AudioPlayer handles playlist auto-advance usually
      }
      notifyListeners();
    });

    _audioPlayer.playbackEventStream.listen(
      (event) {},
      onError: (Object e, StackTrace stackTrace) {
        debugPrint('A stream error occurred: $e');
        // Notify listeners or handle error state if needed
      },
    );

    // Add Player Error Listener
    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        // ...
      }
    });

    _audioPlayer.positionStream.listen((event) {
      // notifyListeners(); // REMOVED: Causes constant rebuilds (lag). Use StreamBuilder for UI.
    });

    _audioPlayer.currentIndexStream.listen((index) {
      if (index != null && index < _songs.length) {
        _currentIndex = index;
        notifyListeners();
      }
    });

    // Listen to shuffle/loop mode changes
    _audioPlayer.shuffleModeEnabledStream.listen(
      (enabled) => notifyListeners(),
    );
    _audioPlayer.loopModeStream.listen((mode) => notifyListeners());
  }

  Future<void> checkPermission() async {
    var status = await Permission.audio.status;
    if (status.isDenied) {
      // We need to request permission for Android 13+ specifically if needed,
      // but permission_handler handles this abstraction well usually.
      // However, for storage we might need storage permission for older android.
      if (await Permission.storage.request().isGranted ||
          await Permission.audio.request().isGranted) {
        _permissionGranted = true;
        await fetchSongs();
      }
    } else if (status.isGranted) {
      _permissionGranted = true;
      await fetchSongs();
    }
    notifyListeners();
  }

  Future<void> fetchSongs() async {
    if (!_permissionGranted) return;
    _songs = await _audioQuery.querySongs(
      sortType: SongSortType.DATE_ADDED,
      orderType: OrderType.DESC_OR_GREATER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    // Setup Audio Source
    final playlist = ConcatenatingAudioSource(
      children: _songs.map((song) {
        // Use Direct File Path (Proven to work)
        if (song.data.isNotEmpty) {
          return AudioSource.file(
            song.data,
            tag: MediaItem(
              id: song.id.toString(),
              album: song.album ?? "Unknown Album",
              title: song.title,
              artist: song.artist ?? "Unknown Artist",
              artUri: Uri.parse(
                "content://media/external/audio/albumart/${song.albumId}",
              ),
            ),
          );
        }

        // Fallback (Rarely needed if query is good)
        Uri sourceUri = Uri.parse(
          "content://media/external/audio/media/${song.id}",
        );
        return AudioSource.uri(
          sourceUri,
          tag: MediaItem(
            id: song.id.toString(),
            album: song.album ?? "Unknown Album",
            title: song.title,
            artist: song.artist ?? "Unknown Artist",
            artUri: Uri.parse(
              "content://media/external/audio/albumart/${song.albumId}",
            ),
          ),
        );
      }).toList(),
    );

    try {
      await _audioPlayer.setAudioSource(playlist, preload: false);
    } catch (e) {
      debugPrint("Error loading audio source: $e");
    }
    notifyListeners();
  }

  void playSong(int index) {
    _currentIndex = index;
    // When playing a specific song, we might want to disable shuffle if it confuses context,
    // or just seek to that index in the shuffle order?
    // standard behavior: just play that song.
    try {
      _audioPlayer.seek(Duration.zero, index: index);
      _audioPlayer.play();
      _isPlaying = true;
    } catch (e) {
      debugPrint("Error playing song: $e");
    }
    notifyListeners();
  }

  void togglePlay() {
    try {
      if (_isPlaying) {
        _audioPlayer.pause();
      } else {
        _audioPlayer.play();
      }
      _isPlaying = !_isPlaying;
    } catch (e) {
      debugPrint("Error toggling play: $e");
    }
    notifyListeners();
  }

  void toggleShuffle() async {
    final enable = !isShuffleModeEnabled;
    if (enable) {
      await _audioPlayer.setShuffleModeEnabled(true);
      await _audioPlayer.shuffle(); // Optional: reshuffle immediately
    } else {
      await _audioPlayer.setShuffleModeEnabled(false);
    }
    notifyListeners();
  }

  void toggleLoop() async {
    final current = loopMode;
    final next = current == LoopMode.off
        ? LoopMode.all
        : current == LoopMode.all
        ? LoopMode.one
        : LoopMode.off;
    await _audioPlayer.setLoopMode(next);
    notifyListeners();
  }

  void playNext() {
    if (_audioPlayer.hasNext) {
      _audioPlayer.seekToNext();
    }
  }

  void playPrevious() {
    if (_audioPlayer.hasPrevious) {
      _audioPlayer.seekToPrevious();
    }
  }

  Future<void> playSource(
    AudioSource source, {
    String? title,
    String? artist,
    String? artworkUrl,
  }) async {
    _currentIndex = null;
    _currentArtworkUrl = artworkUrl; // Store the artwork URL
    _onlineSong = SongModel({
      "_id": DateTime.now().millisecondsSinceEpoch,
      "_display_name": title ?? "Unknown Title",
      "title": title ?? "Unknown Title",
      "artist": artist ?? "Unknown Artist",
      "album": "YouTube Stream",
      "duration": 0,
      "is_music": true,
      "is_alarm": false,
      "is_notification": false,
      "is_podcast": false,
      "is_ringtone": false,
    });

    try {
      debugPrint("AudioProvider: Stopping previous playback...");
      await _audioPlayer.stop();
      debugPrint("AudioProvider: Setting audio source...");
      await _audioPlayer.setAudioSource(source);
      debugPrint("AudioProvider: Source set. Starting playback...");
      _audioPlayer.play();
      _isPlaying = true;
      debugPrint("AudioProvider: Play called.");
    } catch (e, stack) {
      debugPrint("AudioProvider: Error playing source: $e");
      debugPrint("AudioProvider: Stack trace: $stack");
      _onlineSong = null;
      _currentArtworkUrl = null;
    }
    notifyListeners();
  }

  Future<void> playVideoBackground(String videoId, {Duration? startAt}) async {
    try {
      final yt = YoutubeExplode();
      final manifest = await yt.videos.streamsClient.getManifest(videoId);

      // Try Audio Only (highest bitrate)
      var streamInfo = manifest.audioOnly.withHighestBitrate();

      // Fallback to Muxed if needed (sometimes more reliable for direct access)
      // if (streamInfo == null) { ... } // usually manifest.audioOnly is not null if video exists

      // Use the headers required for YouTube
      final streamUrl = streamInfo.url.toString();

      await _audioPlayer.stop();
      _currentVideoId = videoId;
      // We keep isVideoMode true implicitly or we can toggle a flag if we want UI to show artwork

      final audioSource = AudioSource.uri(
        Uri.parse(streamUrl),
        tag: MediaItem(
          id: videoId,
          title: _onlineSong?.title ?? "Unknown Title",
          artist: _onlineSong?.artist ?? "Unknown Artist",
          artUri: _onlineSong?.id != null
              ? Uri.parse("https://img.youtube.com/vi/$videoId/hqdefault.jpg")
              : null,
        ),
      );

      await _audioPlayer.setAudioSource(audioSource, initialPosition: startAt);
      await _audioPlayer.play();
      yt.close();
    } catch (e) {
      debugPrint("Error playing background audio: $e");
      // Fallback or notify error?
    }
  }

  Future<void> playVideo(
    String videoId, {
    String? title,
    String? artist,
  }) async {
    // Stop local audio
    await _audioPlayer.stop();
    _currentIndex = null;
    _currentVideoId = videoId;
    _currentArtworkUrl =
        "https://img.youtube.com/vi/$videoId/hqdefault.jpg"; // Default for video

    _onlineSong = SongModel({
      "_id": DateTime.now().millisecondsSinceEpoch,
      "_display_name": title ?? "Unknown Title",
      "title": title ?? "Unknown Title",
      "artist": artist ?? "Unknown Artist",
      "album": "YouTube Video",
      "duration": 0,
      "is_music": true,
      "is_alarm": false,
      "is_notification": false,
      "is_podcast": false,
      "is_ringtone": false,
    });

    notifyListeners();
  }

  Future<void> playUrl(
    String url, {
    String? title,
    String? artist,
    String? artworkUrl,
    Map<String, String>? headers,
  }) async {
    _currentVideoId = null; // Reset video mode
    await playSource(
      AudioSource.uri(
        Uri.parse(url),
        headers: headers,
        tag: MediaItem(
          id: DateTime.now().millisecondsSinceEpoch
              .toString(), // Temporary ID logic
          title: title ?? "Unknown",
          artist: artist ?? "Unknown",
          artUri: artworkUrl != null ? Uri.parse(artworkUrl) : null,
        ),
      ),
      title: title,
      artist: artist,
    );
    notifyListeners();
  }

  void seek(Duration position) {
    _audioPlayer.seek(position);
  }
}
