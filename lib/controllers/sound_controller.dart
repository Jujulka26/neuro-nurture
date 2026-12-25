import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class SoundController {
  static final SoundController _instance = SoundController._internal();
  factory SoundController() => _instance;
  SoundController._internal();

  static const String clickSfx = 'audio/sfx/click sound.mp3';

  bool _isSoundOn = true;
  bool _isInitialized = false;

  final AudioPlayer _sfxPlayer = AudioPlayer();
  final AudioPlayer _voiceOverPlayer = AudioPlayer();

  bool get isSoundOn => _isSoundOn;

  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;
    final prefs = await SharedPreferences.getInstance();
    _isSoundOn = prefs.getBool('isSoundOn') ?? true;
    await _sfxPlayer.setPlayerMode(PlayerMode.lowLatency);
    // On Android every sound would otherwise take the audio focus and pause the music
    const mixWithMusic = AudioContextAndroid(audioFocus: AndroidAudioFocus.none);
    await _sfxPlayer.setAudioContext(AudioContext(android: mixWithMusic));
    await _voiceOverPlayer.setAudioContext(AudioContext(android: mixWithMusic));
  }

  Future<void> toggleSound(bool isOn) async {
    _isSoundOn = isOn;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isSoundOn', isOn);
    if (!isOn) {
      await _sfxPlayer.stop();
      await _voiceOverPlayer.stop();
    }
  }

  Future<void> playSfx(String audioPath) => _play(_sfxPlayer, audioPath);

  Future<void> playVoiceOver(String audioPath) => _play(_voiceOverPlayer, audioPath);

  Future<void> _play(AudioPlayer player, String audioPath) async {
    if (!_isSoundOn) return;
    try {
      await player.stop();
      await player.play(AssetSource(audioPath));
    } catch (e) {
      // The games wait for their sounds, so a sound problem must not stop them
      debugPrint('Sound not played: $e');
    }
  }

  void dispose() {
    _sfxPlayer.dispose();
    _voiceOverPlayer.dispose();
  }
}
