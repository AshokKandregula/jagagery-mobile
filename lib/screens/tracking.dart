import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';

export 'tracking_revamp.dart';

/// Order tracking: status + parcel + the journey timeline.
class LegacyTrackingScreen extends StatefulWidget {
  const LegacyTrackingScreen({super.key, required this.orderId});
  final int orderId;

  @override
  State<LegacyTrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<LegacyTrackingScreen> {
  Tracking? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Api.fetchTracking(widget.orderId)
        .then((t) {
          setState(() {
            _data = t;
            _loading = false;
          });
        })
        .catchError((Object e) {
          setState(() {
            _error = e.toString();
            _loading = false;
          });
        });
  }

  @override
  Widget build(BuildContext context) {
    final t = _data;
    return Scaffold(
      backgroundColor: kPaper,
      appBar: AppBar(
        title: const Text('Tracking'),
        backgroundColor: kJaggery,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: Text('Loading…'))
          : t == null
          ? Center(child: Text(_error ?? 'Not found.'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  t.order,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Status: ${t.statusDisplay}',
                  style: const TextStyle(color: kInkSoft),
                ),
                const SizedBox(height: 12),
                if (t.courier != null)
                  Text(
                    '${t.courier} · AWB ${t.awb ?? ''}',
                    style: const TextStyle(color: kInkSoft),
                  ),
                const SizedBox(height: 16),
                if (t.courier == null)
                  const Text(
                    'Not shipped yet — we’ll update this as soon as it leaves the mill.',
                    style: TextStyle(color: kInkSoft),
                  )
                else if (t.events.isEmpty)
                  const Text(
                    'No movement yet.',
                    style: TextStyle(color: kInkSoft),
                  )
                else
                  ...t.events.map(
                    (e) => ListTile(
                      leading: const Icon(
                        Icons.circle,
                        size: 12,
                        color: kJaggery,
                      ),
                      title: Text(e.label),
                      subtitle: e.detail.isEmpty ? null : Text(e.detail),
                      trailing: Text(
                        e.happenedAt.split('T').first,
                        style: const TextStyle(fontSize: 12, color: kInkSoft),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
