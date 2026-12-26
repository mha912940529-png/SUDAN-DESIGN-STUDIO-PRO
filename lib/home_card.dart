import 'package:flutter/material.dart';

import 'font_manager.dart';
import 'settings/store.dart';

// بطاقة الأقسام بشكل الواجهة الرئيسية. u هو معامل القياس: العرض ÷ 941
class HomeCard extends StatelessWidget {
  const HomeCard({
    super.key,
    required this.u,
    required this.label,
    required this.icon,
    required this.colors,
    required this.onTap,
    this.content = Colors.white,
    this.arrow = true,
  });

  final double u;
  final String label;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
  final Color content;
  final bool arrow;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      enableFeedback: false,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(8 * u),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24 * u),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          boxShadow: const [
            BoxShadow(
                color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 3))
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: content, size: 58 * u * AppSettings.instance.iconScale),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      textAlign: TextAlign.center,
                      style: FontManager.style(
                          AppSettings.instance.font,
                          TextStyle(
                              fontSize: 22 * u,
                              color: content,
                              fontWeight: FontWeight.w800,
                              height: 1.3))),
                ),
              ),
            ),
            if (arrow)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: CircleAvatar(
                  radius: 14 * u,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.arrow_forward,
                      color: content, size: 20 * u),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
