import 'package:material_ui/material_ui.dart';
import 'package:firebase_database/firebase_database.dart';

class LogPage extends StatefulWidget {
  const LogPage({super.key});

  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  final DatabaseReference _riwayatRef =
      FirebaseDatabase.instance.ref('aquas/riwayat');

  String _formatRiwayatLog(Object? rawData) {
    if (rawData == null) {
      return 'Belum ada data riwayat di aquas/riwayat.';
    }

    if (rawData is Map) {
      final entries = rawData.entries.toList()
        ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));

      final lines = entries.map((entry) {
        final val = entry.value;
        if (val is Map) {
          final waktu = val['waktu'] ?? 'ts:${val['ts'] ?? '-'}';
          final status = val['status'] ?? '-';
          final suhu = val['suhu'] != null ? '${val['suhu']}°C' : '-';
          final rh = val['rh'] != null ? '${val['rh']}%' : '-';
          final tanah = val['tanah_pct'] != null ? '${val['tanah_pct']}%' : '-';
          final pompa = (val['pompa'] == true) ? 'ON' : 'OFF';

          return '[$waktu] $status | Suhu: $suhu | Udara: $rh | Tanah: $tanah | Pompa: $pompa';
        }
        return val.toString();
      }).toList();

      return lines.join('\n');
    }

    return rawData.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'System Log',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Riwayat pembacaan sensor & pompa.',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF9E9E9E),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF101010),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: StreamBuilder<DatabaseEvent>(
                    stream: _riwayatRef.limitToLast(100).onValue,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        );
                      }

                      if (snapshot.hasError) {
                        return SelectableText(
                          'Gagal membaca Firebase:\n${snapshot.error}',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                            color: Colors.redAccent,
                          ),
                        );
                      }

                      final rawData = snapshot.data?.snapshot.value;
                      final formattedLogs = _formatRiwayatLog(rawData);

                      return SingleChildScrollView(
                        reverse: true,
                        child: SelectableText(
                          formattedLogs,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                            height: 1.5,
                            color: Color(0xFFE0E0E0),
                          ),
                        ),
                      );
                    },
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
