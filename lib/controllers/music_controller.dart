import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MusicController with WidgetsBindingObserver {
  static final MusicController _instance = MusicController._internal();
  factory MusicController() => _instance;

  static const String menuMusic = 'audio/music/background music.mp3';
  static const double _menuVolume = 0.2;
  static const Map<String, double> _gameVolumes = {
    'audio/music/Piki - Healing Spell (freetouse.com).mp3': 0.3,
  };
  static const double _otherGameVolume = 0.45;

  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _isMusicOn = true;
  bool _isPreferenceLoaded = false;
  bool _wantsMusic = false; // false on the login and loading screens
  String? _asset;
  int _lastChange = 0;

  MusicController._internal() {
    WidgetsBinding.instance.addObserver(this);
  }

  bool get isMusicOn => _isMusicOn;

  Future<void> loadPreference() async {
    if (_isPreferenceLoaded) return;
    final prefs = await SharedPreferences.getInstance();
    _isMusicOn = prefs.getBool('isMusicOn') ?? true;
    _isPreferenceLoaded = true;
  }

  Future<void> init() => changeBackgroundMusic(menuMusic);

  static double volumeFor(String asset) =>
      asset == menuMusic ? _menuVolume : _gameVolumes[asset] ?? _otherGameVolume;

  Future<void> changeBackgroundMusic(String asset, {bool fadeIn = false}) async {
    // Pages open and close quickly. Only the newest change may go on.
    final change = ++_lastChange;
    bool isOld() => change != _lastChange;

    _wantsMusic = true;
    await loadPreference();
    if (isOld()) return;

    if (_asset != asset) {
      _asset = asset;
      await _bgmPlayer.stop();
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      if (isOld()) return;
      await _bgmPlayer.setSource(AssetSource(asset));
      if (isOld()) return;
    }

    final volume = volumeFor(asset);
    final fades = fadeIn && _isMusicOn;
    await _bgmPlayer.setVolume(fades ? 0 : volume);
    if (isOld() || !_isMusicOn) return;
    await _bgmPlayer.resume();

    if (fades) {
      const steps = 30;
      for (int i = 1; i <= steps; i++) {
        await Future.delayed(const Duration(milliseconds: 33));
        if (isOld()) return;
        await _bgmPlayer.setVolume(volume * i / steps);
      }
    }
  }

  void pauseMusic() {
    _lastChange++;
    _wantsMusic = false;
    _bgmPlayer.pause();
  }

  Future<void> toggleMusic(bool isOn) async {
    _isMusicOn = isOn;
    _isPreferenceLoaded = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isMusicOn', isOn);
    if (isOn) {
      await changeBackgroundMusic(_asset ?? menuMusic);
    } else {
      await _bgmPlayer.pause();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_isMusicOn && _wantsMusic) _bgmPlayer.resume();
    } else {
      _bgmPlayer.pause();
    }
  }
}
