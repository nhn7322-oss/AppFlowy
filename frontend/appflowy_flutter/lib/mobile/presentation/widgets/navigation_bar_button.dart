import 'dart:ui' as ui;

import 'package:appflowy/generated/flowy_svgs.g.dart';
import 'package:appflowy/shared/liquid_glass_button.dart';
import 'package:flowy_infra_ui/flowy_infra_ui.dart';
import 'package:flutter/material.dart';

class NavigationBarButton extends StatelessWidget {
  const NavigationBarButton({
    super.key,
    required this.text,
    required this.icon,
    required this.onTap,
    this.enable = true,
  });

  final String text;
  final FlowySvgData icon;
  final VoidCallback onTap;
  final bool enable;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = 14.0;

    return Opacity(
      opacity: enable ? 1.0 : 0.3,
      child: MornyeGlassPress(
        radius: radius,
        enabled: enable,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            height: 44,
            child: Stack(
              children: [
                Positioned.fill(
                  child: MornyeMotionGlass(
                    sigma: 10,
                    tint: (isDark ? Colors.white : Colors.black)
                        .withValues(alpha: isDark ? 0.12 : 0.06),
                    saturation: 1.25,
                    bodyShade: isDark ? 0.12 : 0.04,
                    fallback: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        color: (isDark ? Colors.white : Colors.black)
                            .withValues(alpha: isDark ? 0.12 : 0.06),
                      ),
                    ),
                  ),
                ),
                Container(
                  decoration: ShapeDecoration(
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        color: (isDark ? Colors.white : Colors.black)
                            .withValues(alpha: isDark ? 0.22 : 0.16),
                      ),
                      borderRadius: BorderRadius.circular(radius),
                    ),
                  ),
                  child: FlowyButton(
                    useIntrinsicWidth: true,
                    expandText: false,
                    iconPadding: 8,
                    leftIcon: FlowySvg(icon),
                    onTap: enable ? onTap : null,
                    text: FlowyText(
                      text,
                      fontSize: 15.0,
                      figmaLineHeight: 18.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
