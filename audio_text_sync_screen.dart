import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart'; // just_audio: ^0.10.5

class AudioTextSyncScreen extends StatefulWidget {
  final String level;
  final String langCode;
  const AudioTextSyncScreen({super.key, required this.level, required this.langCode});

  @override
  State<AudioTextSyncScreen> createState() => _AudioTextSyncScreenState();
}

class _AudioTextSyncScreenState extends State<AudioTextSyncScreen> {
  late AudioPlayer _player;
  List<Map<String, dynamic>> _words = [];
  int _currentWordIndex = -1;
  StreamSubscription<Duration>? _posSub;

  @override
  void initState() {
    super.initState();
    _initAudioAndData();
  }

  Future<void> _initAudioAndData() async {
    // 1️⃣ timestamps.json yükle
    final String jsonData = await rootBundle.loadString('assets/test/timestamps.json');
    final List<dynamic> data = json.decode(jsonData);

    _words =
        data.map((e) {
          return {"text": e["text"].toString(), "startMs": ((e["start"] as num) * 1000).toInt(), "endMs": ((e["end"] as num) * 1000).toInt()};
        }).toList();

    _words.sort((a, b) => (a["startMs"] as int).compareTo(b["startMs"] as int));

    // 2️⃣ Ses dosyasını hazırla
    _player = AudioPlayer();
    await _player.setAsset('assets/test/audio.mp3');

    // 3️⃣ Pozisyona göre kelimeyi güncelle (binary search + milisaniye)
    _posSub = _player.positionStream.listen((pos) {
      final posMs = pos.inMilliseconds;
      final newIndex = _findWordIndex(posMs);
      if (newIndex != _currentWordIndex && newIndex >= 0 && newIndex < _words.length) {
        setState(() => _currentWordIndex = newIndex);
      }
    });

    setState(() {});
  }

  int _findWordIndex(int posMs) {
    int low = 0;
    int high = _words.length - 1;

    while (low <= high) {
      final mid = (low + high) >> 1;
      final start = _words[mid]["startMs"] as int;
      final end = _words[mid]["endMs"] as int;

      if (posMs < start) {
        high = mid - 1;
      } else if (posMs > end) {
        low = mid + 1;
      } else {
        return mid;
      }
    }

    return -1;
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Audio Sync Text")),
      body:
          _words.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  const SizedBox(height: 20),

                  // 🎧 Ses kontrol butonları
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(icon: const Icon(Icons.play_arrow, size: 36), onPressed: () => _player.play()),
                      IconButton(icon: const Icon(Icons.pause, size: 36), onPressed: () => _player.pause()),
                      IconButton(icon: const Icon(Icons.stop, size: 36), onPressed: () => _player.stop()),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // 📜 Metin alanı
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Wrap(
                        runSpacing: 6,
                        spacing: 8,
                        children: List.generate(_words.length, (i) {
                          final isActive = i == _currentWordIndex;
                          final start = _words[i]["startMs"] as int;
                          final end = _words[i]["endMs"] as int;
                          final wordDuration = end - start;

                          // 🔄 Kısa kelimelerde animasyon yok, uzunlarda kısa geçiş
                          final animDuration = wordDuration < 120 ? const Duration(milliseconds: 0) : const Duration(milliseconds: 80);

                          return AnimatedContainer(
                            duration: animDuration,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            decoration: BoxDecoration(color: isActive ? Colors.blueAccent : Colors.transparent, borderRadius: BorderRadius.circular(8)),
                            child: Text(
                              _words[i]["text"],
                              style: TextStyle(color: isActive ? Colors.white : Colors.black87, fontSize: 18, fontWeight: isActive ? FontWeight.bold : FontWeight.normal),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
    );
  }
}
