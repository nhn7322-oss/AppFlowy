import 'package:flutter/material.dart';
import 'liquid_glass_button.dart';

/// A Mornye-style liquid glass button that lets users switch fonts
class CustomFontButton extends StatelessWidget {
  final String currentFont;
  final ValueChanged<String> onFontSelected;

  static const List<String> availableFonts = [
    'Default',
    'Serif',
    'Monospace',
    'Cursive',
  ];

  const CustomFontButton({
    super.key,
    required this.currentFont,
    required this.onFontSelected,
  });

  void _showFontPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.72),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choose Note Font',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              ...availableFonts.map(
                (font) => ListTile(
                  title: Text(
                    font,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: font == 'Default' ? null : font,
                      fontWeight: font == currentFont
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  trailing: font == currentFont
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                  onTap: () {
                    onFontSelected(font);
                    Navigator.pop(sheetContext);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LiquidGlassButton(
      onTap: () => _showFontPicker(context),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.font_download_outlined, color: Colors.white, size: 18),
          const SizedBox(width: 6),
          Text(
            currentFont,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
