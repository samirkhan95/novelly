import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/theme_controller.dart';
import 'image_provider_for_path.dart';

const Color _boiMelaGreen = Color(0xFF1A454F);
const Color _deepTealInk = Color(0xFF12343B);

/// Consistent portrait aspect ratio for all book covers (width / height).
const double kBookCoverAspectRatio = 0.68;

/// Computes the responsive column count for book grids.
/// Fits 3 books per row on standard Android mobile screens, 2 on ultra-narrow
/// containers (< 290px), and 4-5 on tablets/desktops.
int bookGridColumnsForWidth(double availableWidth) {
  if (availableWidth >= 900) return 5;
  if (availableWidth >= 600) return 4;
  if (availableWidth < 290) return 2;
  return 3;
}

/// Computes a safe [SliverGridDelegateWithFixedCrossAxisCount.childAspectRatio]
/// so the 3-column (or responsive) card never overflows vertically across
/// screen sizes and system text-scale settings.
double bookGridChildAspectRatio({
  required double gridWidth,
  required int columns,
  required double crossAxisSpacing,
  required double textScaleFactor,
  bool showPrice = false,
}) {
  final cardWidth =
      ((gridWidth - (columns - 1) * crossAxisSpacing) / columns).clamp(
        70.0,
        260.0,
      );
  final coverHeight = cardWidth / kBookCoverAspectRatio;
  final scaledText = textScaleFactor < 1.0 ? 1.0 : textScaleFactor;
  final infoHeight = (showPrice ? 74.0 : 60.0) * scaledText;
  return cardWidth / (coverHeight + 8.0 + infoHeight);
}

/// Computes a safe height for a horizontal list of [BookStoreCard]s so
/// 2-line titles, author, and optional price never overflow vertically.
double bookCardListHeight({
  required double cardWidth,
  required TextScaler textScaler,
  required bool compact,
  bool showPrice = false,
}) {
  final coverHeight = cardWidth / kBookCoverAspectRatio;
  final titleLineHeight = textScaler.scale(compact ? 12.5 : 13.5) * 1.2 * 2;
  final authorLineHeight = textScaler.scale(compact ? 11.0 : 12.0) * 1.2;
  final priceLineHeight = showPrice
      ? 2.0 + textScaler.scale(compact ? 11.5 : 12.5) * 1.2
      : 0.0;
  return coverHeight +
      7.0 +
      titleLineHeight +
      2.0 +
      authorLineHeight +
      priceLineHeight +
      8.0;
}

/// Framed book cover with a subtle bezel-like rounded border and consistent
/// portrait aspect ratio.
class BookCoverFrame extends StatelessWidget {
  const BookCoverFrame({
    super.key,
    required this.title,
    required this.author,
    required this.theme,
    this.imagePath,
    this.imageBytes,
    this.aspectRatio = kBookCoverAspectRatio,
    this.outerRadius = 12,
    this.innerRadius = 8,
    this.bezelPadding = 4,
  });

  final String title;
  final String author;
  final NovellyThemeData theme;
  final String? imagePath;
  final Uint8List? imageBytes;
  final double aspectRatio;
  final double outerRadius;
  final double innerRadius;
  final double bezelPadding;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: Padding(
        padding: const EdgeInsets.only(right: 5, bottom: 5),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Transform.translate(
                offset: const Offset(5, 5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.isDark
                        ? theme.accentGold.withValues(alpha: 0.78)
                        : _boiMelaGreen,
                    borderRadius: BorderRadius.circular(outerRadius),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: theme.isDark ? const Color(0xFF1A3840) : Colors.white,
                  borderRadius: BorderRadius.circular(outerRadius),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: theme.isDark ? 0.38 : 0.1,
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: _buildCoverImage(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverImage() {
    if (imageBytes != null) {
      return Image.memory(
        imageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        alignment: Alignment.center,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    final path = imagePath;
    if (path != null && path.isNotEmpty) {
      return Image(
        image: imageProviderForPath(path),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        alignment: Alignment.center,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF153A40), Color(0xFF0D292E)],
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    color: Color(0xFFE5AE4D),
                    size: 26,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Georgia',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                  if (author.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      author,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFE5AE4D),
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 5,
            child: ColoredBox(color: Colors.black.withValues(alpha: 0.25)),
          ),
        ],
      ),
    );
  }
}

/// Digital-bookstore book card: framed portrait cover on top, followed by
/// centered title (1-2 lines), author name, and optional price.
class BookStoreCard extends StatelessWidget {
  const BookStoreCard({
    super.key,
    required this.title,
    required this.author,
    required this.theme,
    required this.onTap,
    this.imagePath,
    this.imageBytes,
    this.price,
    this.compact = true,
  });

  final String title;
  final String author;
  final NovellyThemeData theme;
  final VoidCallback onTap;
  final String? imagePath;
  final Uint8List? imageBytes;
  final String? price;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cleanPrice = price?.trim();
    final hasPrice = cleanPrice != null && cleanPrice.isNotEmpty;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          BookCoverFrame(
            title: title,
            author: author,
            theme: theme,
            imagePath: imagePath,
            imageBytes: imageBytes,
          ),
          const SizedBox(height: 7),
          Text(
            title,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.isDark ? Colors.white : _deepTealInk,
              fontSize: compact ? 12.5 : 13.5,
              fontWeight: FontWeight.w600,
              height: 1.2,
              letterSpacing: -0.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            author,
            maxLines: 1,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.mutedColor,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w400,
              height: 1.2,
            ),
          ),
          if (hasPrice) ...[
            const SizedBox(height: 2),
            Text(
              cleanPrice,
              maxLines: 1,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.isDark ? theme.accentGold : _boiMelaGreen,
                fontSize: compact ? 11.5 : 12.5,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
