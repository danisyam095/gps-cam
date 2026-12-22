import 'package:flutter/material.dart';
import '../theme.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({super.key, this.title = 'GPS Cam', this.subtitle, this.trailing, this.compact = false});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18, compact ? 8 : 12, 18, compact ? 0 : 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: GpsCamColors.lime,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.camera_alt_rounded,
                color: GpsCamColors.background, size: 27),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: GpsCamColors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
                if (subtitle != null)
                  Text(subtitle!,
                      style: const TextStyle(color: GpsCamColors.muted, fontSize: 12)),
              ],
            ),
          ),
          trailing ?? const GpsStatusBadge(),
        ],
      ),
    );
  }
}

class GpsStatusBadge extends StatelessWidget {
  const GpsStatusBadge({super.key, this.label = 'GPS siap'});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: GpsCamColors.surfaceRaised,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.my_location_rounded, size: 17, color: GpsCamColors.lime),
          const SizedBox(width: 7),
          Text(label,
              style: const TextStyle(
                color: GpsCamColors.lime,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              )),
        ],
      ),
    );
  }
}
