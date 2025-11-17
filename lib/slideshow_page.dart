import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'main.dart';

class SlideshowPage extends StatefulWidget {
  const SlideshowPage({super.key});

  @override
  State createState() => _SlideshowPageState();
}

class _SlideshowPageState extends State<SlideshowPage> {
  late PageController _pageController;

  Timer? _slideshowTimer;
  Timer? _sleepCheckTimer; // Uyku zamanını kontrol eden timer

  bool isPlaying = true;
  bool showControls = true;
  double fadeOpacity = 1.0;

  late int durationSeconds;

  bool _isSleepTime = false; // Uyku moduna ait değişken

  @override
  void initState() {
    super.initState();

    _pageController = PageController();

    final appState = Provider.of<AppState>(context, listen: false);
    durationSeconds = appState.durationInSeconds.toInt();

    WakelockPlus.enable();

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSleepTime(appState);

      if (!_isSleepTime) {
        _startSlideshowTimer();
      }

      _sleepCheckTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
        _checkSleepTime(appState);
      });
    });

    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) _hideControls();
    });
  }

// uyku modu kontrol
  void _checkSleepTime(AppState appState) {
    final TimeOfDay? sleepTime = appState.endTime;
    final TimeOfDay? wakeTime = appState.startTime;

    if (sleepTime == null || wakeTime == null) {
      if (_isSleepTime) {
        setState(() => _isSleepTime = false);
        _startSlideshowTimer();
      }
      return;
    }

    final now = DateTime.now();

    final sleepDateTime = DateTime(
      now.year,
      now.month,
      now.day,
      sleepTime.hour,
      sleepTime.minute,
    );

    final wakeDateTime = DateTime(
      now.year,
      now.month,
      now.day,
      wakeTime.hour,
      wakeTime.minute,
    );

    bool shouldBeAsleep = false;

    if (sleepDateTime.isAfter(wakeDateTime)) {
      if (now.isAfter(sleepDateTime) || now.isBefore(wakeDateTime)) {
        shouldBeAsleep = true;
      }
    } else {
      if (now.isAfter(sleepDateTime) && now.isBefore(wakeDateTime)) {
        shouldBeAsleep = true;
      }
    }

    if (shouldBeAsleep && !_isSleepTime) {
      setState(() => _isSleepTime = true);
      _slideshowTimer?.cancel();
    } else if (!shouldBeAsleep && _isSleepTime) {
      setState(() => _isSleepTime = false);
      _startSlideshowTimer();
    }
  }

// slayt süresi
  void _startSlideshowTimer() {
    _slideshowTimer?.cancel();
    if (!isPlaying) return;

    _slideshowTimer =
        Timer.periodic(Duration(seconds: durationSeconds), (timer) async {
      if (!mounted) return;

      if (_isSleepTime) {
        timer.cancel();
        return;
      }

      await _fadeOut();

      final images =
          Provider.of<AppState>(context, listen: false).selectedImages;

      if (images.isEmpty) return;

      int nextPage = (_pageController.page ?? 0).toInt() + 1;

      if (nextPage >= images.length) {
        nextPage = 0;
      }

      _pageController.jumpToPage(nextPage);

      await _fadeIn();
    });
  }

// animasyon
  Future _fadeOut() async {
    setState(() => fadeOpacity = 0.0);
    await Future.delayed(const Duration(milliseconds: 300));
  }

  Future _fadeIn() async {
    setState(() => fadeOpacity = 1.0);
    await Future.delayed(const Duration(milliseconds: 300));
  }

// başlat-durdur
  void togglePlay() {
    setState(() => isPlaying = !isPlaying);

    if (isPlaying) {
      _startSlideshowTimer();
    } else {
      _slideshowTimer?.cancel();
    }
  }

// başlat-durdur arayüzü gizleme
  void _hideControls() {
    if (!mounted) return;
    setState(() => showControls = false);
  }

  void _showControls() {
    if (!mounted) return;

    setState(() => showControls = true);

    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) _hideControls();
    });
  }

// süre ayarı
  void increaseSpeed() {
    if (durationSeconds > 1) {
      setState(() => durationSeconds--);
      _startSlideshowTimer();
    }
  }

  void decreaseSpeed() {
    if (durationSeconds < 60) {
      setState(() => durationSeconds++);
      _startSlideshowTimer();
    }
  }

  @override
  void dispose() {
    _slideshowTimer?.cancel();
    _sleepCheckTimer?.cancel();

    _pageController.dispose();

    WakelockPlus.disable();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    super.dispose();
  }

// uyku modu arayüzü
  @override
  Widget build(BuildContext context) {
    if (_isSleepTime) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Text(
            "Uyku Modu Aktif...",
            style: TextStyle(
                color: Colors.grey[700],
                fontSize: 24,
                decoration: TextDecoration.none),
          ),
        ),
      );
    }

    final images = Provider.of<AppState>(context).selectedImages;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _showControls,
        child: Stack(
          children: [
            AnimatedOpacity(
              opacity: fadeOpacity,
              duration: const Duration(milliseconds: 300),
              child: PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return Center(
                    child: Image.file(
                      File(images[index].path),
                      fit: BoxFit.contain,
                    ),
                  );
                },
              ),
            ),
            Positioned(
              right: 20,
              top: 20,
              child: AnimatedOpacity(
                opacity: showControls ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                child: Text(
                  _getDateTime(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                opacity: showControls ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _controlButton(Icons.remove, decreaseSpeed),
                    const SizedBox(width: 10),
                    Text(
                      "$durationSeconds sn",
                      style: const TextStyle(color: Colors.white, fontSize: 22),
                    ),
                    const SizedBox(width: 10),
                    _controlButton(Icons.add, increaseSpeed),
                    const SizedBox(width: 40),
                    _controlButton(
                      isPlaying ? Icons.pause : Icons.play_arrow,
                      togglePlay,
                    ),
                    const SizedBox(width: 40),
                    _controlButton(
                      Icons.close,
                      () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controlButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        onTap();
        _showControls();
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }

  String _getDateTime() {
    final now = DateTime.now();
    return "${now.day}.${now.month}.${now.year} "
        "${now.hour.toString().padLeft(2, '0')}:"
        "${now.minute.toString().padLeft(2, '0')}";
  }
}
