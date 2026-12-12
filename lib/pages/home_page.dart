import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_database/firebase_database.dart';
import '../widgets/info_banner_card.dart';
import '../widgets/sensor_card.dart';
import '../widgets/status_badge.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final DatabaseReference _terkiniRef =
      FirebaseDatabase.instance.ref('aquas/terkini');
  final DatabaseReference _offsetRef =
      FirebaseDatabase.instance.ref('.info/serverTimeOffset');

  StreamSubscription<DatabaseEvent>? _terkiniSub;
  StreamSubscription<DatabaseEvent>? _offsetSub;
  Timer? _statusCheckTimer;

  int _serverTimeOffsetMs = 0;
  int? _lastDeviceTimestampMs;

  bool isOnline = false;
  bool isPumpOn = false;
  String lastUpdated = 'Menunggu data...';
  String mediaStatus = '-';
  String lastWatered = '-';
  String airTemp = '--';
  String airHumidity = '--';
  String mediaHumidity = '--';

  @override
  void initState() {
    super.initState();
    _listenServerOffset();
    _listenTerkiniData();

    // Cek selisih waktu setiap 1 detik agar otomatis Offline jika ESP32 berhenti kirim > 40s
    _statusCheckTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _evaluateOnlineStatus();
    });
  }

  // Mengambil offset waktu akurat dari server Firebase agar tidak terpengaruh jam HP yang meleset
  void _listenServerOffset() {
    _offsetSub = _offsetRef.onValue.listen((event) {
      final offset = event.snapshot.value;
      if (offset is num) {
        _serverTimeOffsetMs = offset.toInt();
        _evaluateOnlineStatus();
      }
    });
  }

  // Mendengarkan data terbaru dari node aquas/terkini
  void _listenTerkiniData() {
    _terkiniSub = _terkiniRef.onValue.listen((event) {
      final rawData = event.snapshot.value;
      if (rawData is! Map) return;

      final int? parsedTsMs = _parseDeviceTimestampMs(rawData);

      setState(() {
        _lastDeviceTimestampMs = parsedTsMs;
        isPumpOn = rawData['pompa'] == true;
        lastUpdated = rawData['waktu']?.toString() ?? 'Menunggu data...';
        mediaStatus = rawData['status']?.toString() ?? '-';
        lastWatered = rawData['siram_terakhir']?.toString() ?? '-';
        airTemp = rawData['suhu']?.toString() ?? '--';
        airHumidity = rawData['rh']?.toString() ?? '--';
        mediaHumidity = rawData['tanah_pct']?.toString() ?? '--';
      });

      _evaluateOnlineStatus();
    });
  }

  // Konversi nilai 'ts' (baik 10-digit detik maupun 13-digit milidetik) atau 'waktu' ke milidetik
  int? _parseDeviceTimestampMs(Map<dynamic, dynamic> data) {
    final rawTs = data['ts'];
    if (rawTs is num) {
      final int tsVal = rawTs.toInt();
      // Jika 10 digit (detik, misal 1797092746), kalikan 1000 menjadi milidetik
      return tsVal < 100000000000 ? tsVal * 1000 : tsVal;
    }

    final rawWaktu = data['waktu']?.toString();
    if (rawWaktu != null && rawWaktu.isNotEmpty) {
      final parsedDate = DateTime.tryParse(rawWaktu.replaceFirst(' ', 'T'));
      if (parsedDate != null) {
        return parsedDate.millisecondsSinceEpoch;
      }
    }

    return null;
  }

  // Membandingkan waktu server saat ini dengan timestamp terakhir dari alat (ambang batas 40 detik)
  void _evaluateOnlineStatus() {
    if (_lastDeviceTimestampMs == null) {
      if (isOnline && mounted) {
        setState(() => isOnline = false);
      }
      return;
    }

    final int estimatedServerNowMs =
        DateTime.now().millisecondsSinceEpoch + _serverTimeOffsetMs;
    final int diffMs = estimatedServerNowMs - _lastDeviceTimestampMs!;

    final bool currentOnlineState = diffMs < 40000;

    if (currentOnlineState != isOnline && mounted) {
      setState(() {
        isOnline = currentOnlineState;
      });
    }
  }

  @override
  void dispose() {
    _statusCheckTimer?.cancel();
    _terkiniSub?.cancel();
    _offsetSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Aquas',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Monitor suhu, humidity serta kelembapan tanah.',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF9E9E9E),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ConnectionBadge(isOnline: isOnline),
                  PumpStatusBadge(isPumpOn: isPumpOn),
                ],
              ),
              const SizedBox(height: 16),
              InfoBannerCard(text: lastUpdated),
              const SizedBox(height: 16),
              InfoBannerCard(text: 'Status: $mediaStatus'),
              const SizedBox(height: 16),
              InfoBannerCard(text: 'Terakhir Penyiraman: $lastWatered'),
              const SizedBox(height: 16),
              SensorCard(
                icon: Icons.thermostat_outlined,
                title: 'Suhu Udara',
                value: airTemp,
                unit: '°C',
              ),
              const SizedBox(height: 16),
              SensorCard(
                icon: Icons.water_drop_outlined,
                title: 'Kelembapan Udara',
                value: airHumidity,
                unit: '%',
              ),
              const SizedBox(height: 16),
              SensorCard(
                icon: Icons.waves_rounded,
                title: 'Kelembapan Media',
                value: mediaHumidity,
                unit: '%',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
