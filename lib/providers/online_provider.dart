import 'package:flutter/material.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:path_provider/path_provider.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:io';

class OnlineProvider extends ChangeNotifier {
  final YoutubeExplode _yt = YoutubeExplode();

  // Search State
  bool _isLoading = false;
  List<Video> _searchResults = [];
  String _error = '';

  bool get isLoading => _isLoading;
  List<Video> get searchResults => _searchResults;
  String get error => _error;

  // Search Function
  Future<void> search(String query) async {
    if (query.isEmpty) return;

    _isLoading = true;
    _error = '';
    _searchResults = [];
    notifyListeners();

    try {
      // Search for videos
      final result = await _yt.search.search(query);
      _searchResults = result.whereType<Video>().toList();
    } catch (e) {
      _error = "Failed to search: $e";
      debugPrint("YouTube Search Error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get Stream Audio Source
  Future<AudioSource?> getAudioSource(Video video) async {
    try {
      debugPrint("Getting manifest for ${video.id}...");
      final manifest = await _yt.videos.streamsClient.getManifest(video.id);

      // Try audio-only first
      StreamInfo? streamInfo = manifest.audioOnly.isNotEmpty
          ? manifest.audioOnly.withHighestBitrate()
          : null;

      // Fallback to muxed
      if (streamInfo == null && manifest.muxed.isNotEmpty) {
        streamInfo = manifest.muxed.withHighestBitrate();
      }

      if (streamInfo != null) {
        debugPrint("Found Stream: ${streamInfo.url}");
        return AudioSource.uri(
          Uri.parse(streamInfo.url.toString()),
          headers: {
            "User-Agent":
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
          },
          tag: MediaItem(
            id: video.id.value,
            title: video.title,
            artist: video.author,
            artUri: Uri.parse(video.thumbnails.mediumResUrl),
            duration: video.duration,
          ),
        );
      }

      debugPrint("No usable streams found.");
      return null;
    } catch (e) {
      debugPrint("Stream Source Error for ${video.id}: $e");
      return null;
    }
  }

  Future<String> downloadSong(Video video) async {
    try {
      final manifest = await _yt.videos.streamsClient.getManifest(video.id);

      // Get highest bitrate audio-only stream
      StreamInfo? streamInfo = manifest.audioOnly.isNotEmpty
          ? manifest.audioOnly.withHighestBitrate()
          : null;

      // Fallback to muxed if no audio-only
      if (streamInfo == null && manifest.muxed.isNotEmpty) {
        streamInfo = manifest.muxed.withHighestBitrate();
      }

      if (streamInfo == null) {
        throw Exception("No usable audio stream found");
      }

      final stream = _yt.videos.streamsClient.get(streamInfo);

      final dir = await getApplicationDocumentsDirectory();
      // Sanitize filename
      final filename = video.title.replaceAll(RegExp(r'[^\w\s\.-]'), '');

      final filePath = "${dir.path}/$filename.mp3";
      final file = File(filePath);

      final fileStream = file.openWrite();
      await stream.pipe(fileStream);
      await fileStream.flush();
      await fileStream.close();

      return "Downloaded to $filePath";
    } catch (e) {
      debugPrint("Download Error: $e");
      return "Download Failed: $e";
    }
  }

  @override
  void dispose() {
    _yt.close();
    super.dispose();
  }
}
