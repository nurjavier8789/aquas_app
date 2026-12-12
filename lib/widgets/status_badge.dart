import 'package:material_ui/material_ui.dart';

class ConnectionBadge extends StatelessWidget {
  final bool isOnline;

  const ConnectionBadge({super.key, required this.isOnline});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isOnline ? 'Online' : 'Offline',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isOnline ? Colors.greenAccent : Colors.white,
        ),
      ),
    );
  }
}

class PumpStatusBadge extends StatelessWidget {
  final bool isPumpOn;

  const PumpStatusBadge({super.key, required this.isPumpOn});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: isPumpOn
            ? Colors.green.withValues(alpha: 0.18)
            : Colors.red.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPumpOn
              ? Colors.greenAccent.withValues(alpha: 0.5)
              : Colors.redAccent.withValues(alpha: 0.5),
        ),
      ),
      child: Text(
        isPumpOn ? 'Pompa: ON' : 'Pompa: OFF',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isPumpOn ? Colors.greenAccent : Colors.redAccent,
        ),
      ),
    );
  }
}
