import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../adaptive.dart';
import '../api.dart';
import '../theme.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, required this.orderId, this.trackingLoader});
  final int orderId;
  final Future<Tracking> Function(int id)? trackingLoader;

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  Tracking? _tracking;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tracking = await (widget.trackingLoader ?? Api.fetchTracking)(
        widget.orderId,
      );
      if (mounted) {
        setState(() {
          _tracking = tracking;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tracking = _tracking;
    Widget body;
    if (_loading) {
      body = const Center(child: AdaptiveProgress());
    } else if (tracking == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48, color: kInkSoft),
              const SizedBox(height: 10),
              Text(
                _error ?? 'Tracking is not available yet.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              AdaptivePrimaryButton(label: 'Retry', onPressed: _load),
            ],
          ),
        ),
      );
    } else {
      final list = ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            tracking.order,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              color: kInk,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            tracking.statusDisplay,
            style: const TextStyle(color: kAmber, fontWeight: FontWeight.w700),
          ),
          if (tracking.expectedDelivery != null) ...[
            const SizedBox(height: 3),
            Text(
              'Expected ${tracking.expectedDelivery}',
              style: const TextStyle(color: kInkSoft),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            height: 190,
            decoration: BoxDecoration(
              color: const Color(0xFFE4D7C4),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: _MapPainter()),
                ),
                const Positioned(
                  left: 42,
                  bottom: 38,
                  child: Icon(Icons.location_on, size: 34, color: kJaggery),
                ),
                Positioned(
                  right: 32,
                  top: 32,
                  child: Icon(
                    tracking.courier == null
                        ? Icons.inventory_2_outlined
                        : Icons.local_shipping,
                    size: 34,
                    color: kAmber,
                  ),
                ),
                Positioned(
                  left: 14,
                  top: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Anakapalli → you',
                      style: TextStyle(color: kInk, fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (tracking.courier != null)
            _InfoCard(
              children: [
                _row('Courier', tracking.courier!),
                _row('AWB', tracking.awb ?? 'Being assigned'),
                if (tracking.deliveryPartnerName != null)
                  _row('Delivery partner', tracking.deliveryPartnerName!),
                if (tracking.deliveryPartnerPhone != null) ...[
                  const SizedBox(height: 8),
                  AdaptivePrimaryButton(
                    label: 'Copy partner number',
                    icon: Icons.phone_outlined,
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: tracking.deliveryPartnerPhone!),
                      );
                    },
                  ),
                ],
              ],
            )
          else
            const _InfoCard(
              children: [
                Text(
                  'Your pack is still at the mill. Courier details appear after dispatch.',
                  style: TextStyle(color: kInkSoft),
                ),
              ],
            ),
          if (tracking.items.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text(
              'In this parcel',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: kInk,
              ),
            ),
            const SizedBox(height: 8),
            ...tracking.items.map(
              (item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.productName} × ${item.quantity}',
                        style: const TextStyle(color: kInk),
                      ),
                    ),
                    Text(
                      item.lotCode == null
                          ? '${item.packSizeGrams}g'
                          : 'Lot ${item.lotCode}',
                      style: const TextStyle(color: kInkSoft, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Text(
            'Journey',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: kInk,
            ),
          ),
          const SizedBox(height: 8),
          if (tracking.events.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'The first movement update will appear here.',
                style: TextStyle(color: kInkSoft),
              ),
            )
          else
            ...tracking.events.asMap().entries.map(
              (entry) => _TimelineEvent(
                event: entry.value,
                last: entry.key == tracking.events.length - 1,
              ),
            ),
        ],
      );
      body = usesCupertino(context)
          ? list
          : RefreshIndicator(onRefresh: _load, child: list);
    }
    return AdaptivePage(title: 'Track order', child: body);
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: kInkSoft)),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(color: kInk, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({required this.event, required this.last});
  final TrackingEvent event;
  final bool last;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          child: Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: kJaggery,
                  shape: BoxShape.circle,
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(width: 2, color: const Color(0xFFD3C5B5)),
                ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                if (event.detail.isNotEmpty)
                  Text(
                    event.detail,
                    style: const TextStyle(color: kInkSoft, fontSize: 13),
                  ),
                if (event.happenedAt.isNotEmpty)
                  Text(
                    event.happenedAt.split('T').first,
                    style: const TextStyle(color: kAmber, fontSize: 11),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _MapPainter extends CustomPainter {
  const _MapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final minor = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 2;
    for (var x = 16.0; x < size.width; x += 44) {
      canvas.drawLine(Offset(x, 0), Offset(x + 30, size.height), minor);
    }
    final route = Paint()
      ..color = kJaggery
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(58, size.height - 46)
      ..cubicTo(
        size.width * .35,
        size.height * .48,
        size.width * .65,
        size.height * .65,
        size.width - 48,
        48,
      );
    canvas.drawPath(path, route);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
