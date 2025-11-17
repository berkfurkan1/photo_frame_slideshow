import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'slideshow_page.dart';
import 'dart:io';

class AppState extends ChangeNotifier {
  double _durationInSeconds = 5.0; // Varsayılan süre 5 saniye
  List<XFile> _selectedImages = [];

  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  AppState() {
    loadSettings(); // uygulama açılınca kayıtlı ayarları yükler
  }

  double get durationInSeconds => _durationInSeconds;
  List<XFile> get selectedImages => _selectedImages;
  TimeOfDay? get startTime => _startTime;
  TimeOfDay? get endTime => _endTime;

  void setDuration(double seconds) {
    _durationInSeconds = seconds;
    notifyListeners();
    saveSettings();
  }

  void setImages(List<XFile> images) {
    _selectedImages = images;
    notifyListeners();
  }

  void setStartTime(TimeOfDay time) {
    _startTime = time;
    notifyListeners();
    saveSettings();
  }

  void setEndTime(TimeOfDay time) {
    _endTime = time;
    notifyListeners();
    saveSettings();
  }

// ayarları cihaz hafızasına kaydeder
  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('duration', _durationInSeconds);

    if (_startTime != null) {
      await prefs.setInt('start_hour', _startTime!.hour);
      await prefs.setInt('start_minute', _startTime!.minute);
    }
    if (_endTime != null) {
      await prefs.setInt('end_hour', _endTime!.hour);
      await prefs.setInt('end_minute', _endTime!.minute);
    }
  }

// kayıtlı ayarları çek
  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    _durationInSeconds = prefs.getDouble('duration') ?? 5.0;

    int? startHour = prefs.getInt('start_hour');
    int? startMinute = prefs.getInt('start_minute');
    if (startHour != null && startMinute != null) {
      _startTime = TimeOfDay(hour: startHour, minute: startMinute);
    }

    int? endHour = prefs.getInt('end_hour');
    int? endMinute = prefs.getInt('end_minute');
    if (endHour != null && endMinute != null) {
      _endTime = TimeOfDay(hour: endHour, minute: endMinute);
    }

    notifyListeners();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    ChangeNotifierProvider(
      create: (context) => AppState(),
      child: const PhotoFrameApp(),
    ),
  );
}

class PhotoFrameApp extends StatelessWidget {
  const PhotoFrameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Photo Frame Slideshow',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Colors.white),
          headlineMedium: TextStyle(color: Colors.white),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  Future<void> _pickImages(BuildContext context) async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> images = await picker.pickMultipleMedia();
    if (images.isNotEmpty) {
      Provider.of<AppState>(context, listen: false).setImages(images);
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStartTime) async {
    final appState = Provider.of<AppState>(context, listen: false);

    TimeOfDay? initialTime =
        isStartTime ? appState.startTime : appState.endTime;
    initialTime ??= isStartTime
        ? const TimeOfDay(hour: 8, minute: 0)
        : const TimeOfDay(hour: 22, minute: 0);

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null) {
      if (isStartTime) {
        appState.setStartTime(picked);
      } else {
        appState.setEndTime(picked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final duration = appState.durationInSeconds;
    final images = appState.selectedImages;

    final materialLocalizations = MaterialLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fotoğraf Çerçevesi Ayarları'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // süre ayarı
              Text(
                'Görüntüleme Süresi: ${duration.toStringAsFixed(0)} saniye',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Slider(
                value: duration,
                min: 1,
                max: 60,
                divisions: 59,
                label: duration.toStringAsFixed(0),
                onChanged: (double value) {
                  appState.setDuration(value);
                },
              ),
              const Divider(color: Colors.grey),
              // slayt zamanlaması
              Text(
                'Slayt Zamanlaması (Uyku Modu)',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                      child: const Text('Uyku Başlangıç Saati (Kapanış):')),
                  ElevatedButton(
                    onPressed: () => _selectTime(context, false),
                    child: Text(
                      appState.endTime != null
                          ? materialLocalizations
                              .formatTimeOfDay(appState.endTime!)
                          : 'Seç (Örn: 22:00)',
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: const Text('Uyku Bitiş Saati (Açılış):')),
                  ElevatedButton(
                    onPressed: () => _selectTime(context, true),
                    child: Text(
                      appState.startTime != null
                          ? materialLocalizations
                              .formatTimeOfDay(appState.startTime!)
                          : 'Seç (Örn: 08:00)',
                    ),
                  ),
                ],
              ),
              const Divider(color: Colors.grey),
              // resim seçme
              ElevatedButton(
                onPressed: () => _pickImages(context),
                child: const Text('Galeriden Resim Seç'),
              ),
              const SizedBox(height: 10),
              Text('${images.length} resim seçildi.'),
              Container(
                height: 200,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: images.length,
                  itemBuilder: (context, index) {
                    return Image.file(
                      File(images[index].path),
                      fit: BoxFit.cover,
                    );
                  },
                ),
              ),
              const Divider(color: Colors.grey),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: images.isEmpty
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SlideshowPage(),
                            ),
                          );
                        },
                  child: const Text(
                    'Slayt Gösterisini Başlat',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
