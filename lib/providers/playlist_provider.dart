import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalPlaylist {
  final String id;
  final String name;
  final List<int> songIds;

  LocalPlaylist({required this.id, required this.name, required this.songIds});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'songIds': songIds};

  factory LocalPlaylist.fromJson(Map<String, dynamic> json) {
    return LocalPlaylist(
      id: json['id'],
      name: json['name'],
      songIds: List<int>.from(json['songIds']),
    );
  }
}

class PlaylistProvider extends ChangeNotifier {
  List<LocalPlaylist> _playlists = [];
  bool _isLoading = true;

  List<LocalPlaylist> get playlists => _playlists;
  bool get isLoading => _isLoading;

  PlaylistProvider() {
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('playlists');
    if (data != null) {
      final List<dynamic> jsonList = jsonDecode(data);
      _playlists = jsonList.map((e) => LocalPlaylist.fromJson(e)).toList();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _savePlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(_playlists.map((e) => e.toJson()).toList());
    await prefs.setString('playlists', data);
    notifyListeners();
  }

  String createPlaylist(String name) {
    final newPlaylist = LocalPlaylist(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      songIds: [],
    );
    _playlists.add(newPlaylist);
    _savePlaylists();
    return newPlaylist.id;
  }

  void deletePlaylist(String id) {
    _playlists.removeWhere((p) => p.id == id);
    _savePlaylists();
  }

  void addToPlaylist(String playlistId, List<int> newSongIds) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      final currentIds = Set<int>.from(_playlists[index].songIds);
      currentIds.addAll(newSongIds);

      _playlists[index] = LocalPlaylist(
        id: _playlists[index].id,
        name: _playlists[index].name,
        songIds: currentIds.toList(),
      );
      _savePlaylists();
    }
  }

  void removeFromPlaylist(String playlistId, int songId) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      final currentIds = List<int>.from(_playlists[index].songIds);
      currentIds.remove(songId);

      _playlists[index] = LocalPlaylist(
        id: _playlists[index].id,
        name: _playlists[index].name,
        songIds: currentIds,
      );
      _savePlaylists();
    }
  }

  // Rename? Maybe later
}
