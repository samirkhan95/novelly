import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme_controller.dart';

/// Shared accent-shaded top bar used across primary Novelly screens.
class NovellyTopBar extends StatelessWidget {
  const NovellyTopBar({
    required this.theme,
    this.title,
    this.titleWidget,
    this.titleFontSize = 25,
    this.titleLetterSpacing = -0.3,
    this.showBack = false,
    this.onBack,
    this.trailing = const [],
    this.horizontalPadding = 16,
    this.topPadding = 6,
    this.bottomPadding = 14,
    super.key,
  }) : assert(title != null || titleWidget != null);

  final NovellyThemeData theme;
  final String? title;
  final Widget? titleWidget;
  final double titleFontSize;
  final double titleLetterSpacing;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget> trailing;
  final double horizontalPadding;
  final double topPadding;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final ink = theme.topBarInkColor;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: theme.topBarGradientColors,
          ),
          border: Border(
            bottom: BorderSide(
              color: theme.accentGold.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF12343B).withValues(
                alpha: theme.isDark ? 0.36 : 0.24,
              ),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              showBack ? (horizontalPadding - 8).clamp(4.0, 28.0) : horizontalPadding,
              6,
              horizontalPadding,
              14,
            ),
            child: SizedBox(
              height: 48,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (showBack) ...[
                    IconButton(
                      tooltip: 'Back',
                      onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: ink,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 2),
                  ],
                  Expanded(
                    child: titleWidget ??
                        Text(
                          title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ink,
                            fontFamily: 'Georgia',
                            fontSize: titleFontSize,
                            fontWeight: FontWeight.w700,
                            letterSpacing: titleLetterSpacing,
                          ),
                        ),
                  ),
                  ...trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
