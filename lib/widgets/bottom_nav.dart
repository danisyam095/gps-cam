import 'package:flutter/material.dart';
import '../theme.dart';

class GpsBottomNav extends StatelessWidget {
  const GpsBottomNav({super.key, required this.currentIndex, required this.onChanged});
  final int currentIndex;
  final ValueChanged<int> onChanged;

  static const _items = [
    (Icons.camera_alt_outlined, Icons.camera_alt_rounded, 'Camera'),
    (Icons.image_outlined, Icons.image_rounded, 'Galeri'),
    (Icons.map_outlined, Icons.map_rounded, 'Maps'),
    (Icons.settings_outlined, Icons.settings_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: GpsCamColors.background,
        border: Border(top: BorderSide(color: GpsCamColors.line, width: 0.6)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(_items.length, (index) {
            final item = _items[index];
            final selected = currentIndex == index;
            return Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => onChanged(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(selected ? item.$2 : item.$1,
                          color: selected ? GpsCamColors.lime : GpsCamColors.white,
                          size: 27),
                      const SizedBox(height: 4),
                      Text(item.$3,
                          style: TextStyle(
                            color: selected ? GpsCamColors.lime : GpsCamColors.white,
                            fontSize: 12,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          )),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
