import 'dart:async';
import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class AudioHudService with ChangeNotifier {
  final FlutterTts _tts = FlutterTts();
  final Queue<String> _queue = Queue();
  bool _isSpeaking = false;
  bool _isMuted = false;

  bool get isMuted => _isMuted;

  AudioHudService() {
    _configure(); 
  }

  Future<void> _configure() async {
    try {
      await _tts.setLanguage('en-IN');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      _tts.setCompletionHandler(_onSpeechComplete);
    } catch (e) {
      debugPrint('[AudioHUD] TTS configure error: $e');
    }
  }

  void _onSpeechComplete() {
    _isSpeaking = false;
    _processQueue();
  }

  void _processQueue() {
    if (_isMuted || _isSpeaking || _queue.isEmpty) return;
    _isSpeaking = true;
    final message = _queue.removeFirst();
    _tts.speak(message).catchError((e) {
      debugPrint('[AudioHUD] speak error: $e');
      _isSpeaking = false;
      _processQueue();
    });
  }

  void speak(String message) {
    if (_isMuted) return;
    _queue.add(message);
    _processQueue();
  }

  void toggleMute() {
    _isMuted = !_isMuted;
    if (_isMuted) {
      _tts.stop();
      _isSpeaking = false;
      _queue.clear();
    }
    notifyListeners();
  }

  void setMuted(bool muted) {
    _isMuted = muted;
    if (_isMuted) {
      _tts.stop();
      _isSpeaking = false;
      _queue.clear();
    }
    notifyListeners();
  }

  // Announcement helpers
  void announceRiderStopped(String name) =>
      speak('Warning! $name has stopped ahead.');

  void announceDestinationDistance(double km) =>
      speak('Destination in ${km.toStringAsFixed(1)} kilometres.');

  void announceRiderJoined(String name) =>
      speak('$name has joined the convoy.');

  void announceRiderLeft(String name) => speak('$name has left the convoy.');

  void announceLowBattery(String name) =>
      speak("$name's battery is running low.");

  void announceSOS(String name) =>
      speak('Emergency! $name may need help. Check immediately.');

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }
}
