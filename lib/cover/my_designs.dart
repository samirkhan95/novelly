import 'dart:convert';

import 'package:flutter/material.dart';

import '../main_page/discover.dart';
import '../main_page/novelly_bottom_navigation.dart';
import '../main_page/writer_profile.dart';
import '../theme/theme_controller.dart';
import 'cover_design.dart';
import 'cover_design_form.dart';
import '../services/content_api.dart';
import '../widgets/book_store_card.dart';
import '../widgets/novelly_top_bar.dart';

const _ink = Color(0xFF173B43);
const _muted = Color(0xFF6E787A);
const _paper = Color(0xFFFAF7F2);

class MyDesignsScreen extends StatefulWidget {
  const MyDesignsScreen({
    this.covers = const [],
    this.drafts = const [],
    this.showBack = false,
    super.key,
  });

  final List<CoverDesign> covers;
  final List<CoverDesign> drafts;
  final bool showBack;

  @override
  State<MyDesignsScreen> createState() => _MyDesignsScreenState();
}

class _MyDesignsScreenState extends State<MyDesignsScreen> {
  int _selectedTab = 0;
  late final CoverArtistWorkspace _workspace;

  bool get _canManageDesigns => WriterProfileScreen.currentUser.isCoverArtist;
  List<CoverDesign> get _selectedDesigns =>
      _selectedTab == 0 ? _workspace.covers : _workspace.drafts;

  @override
  void initState() {
    super.initState();
    final account = WriterProfileScreen.currentUser;
    _workspace = CoverArtistWorkspace.forAccount(
      account.accountId,
      initialCovers: widget.covers,
      initialDrafts: widget.drafts,
    );
    _loadDesigns();
  }

  Future<void> _loadDesigns() async {
    try {
      final result = await ContentApi().get('/api/cover-designs/mine');
      if (result is! List) {
        throw const ContentApiException(
          'The backend returned an invalid design list.',
        );
      }
      final designs = result
          .whereType<Map<String, dynamic>>()
          .map(_designFromJson)
          .toList();
      if (!mounted) return;
      setState(() {
        _workspace.covers
          ..clear()
          ..addAll(designs.where((design) => !design.isDraft));
        _workspace.drafts
          ..clear()
          ..addAll(designs.where((design) => design.isDraft));
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load your designs: $error')),
      );
    }
  }

  CoverDesign _designFromJson(Map<String, dynamic> json) {
    final image = json['imageBase64'];
    final color = json['color'];
    final api = ContentApi();
    return CoverDesign(
      id: json['id'] is String ? json['id'] as String : '',
      title: json['title'] is String ? json['title'] as String : '',
      creator: json['creator'] is String ? json['creator'] as String : '',
      author: json['author'] is String ? json['author'] as String : '',
      year: json['year'] is String ? json['year'] as String : '',
      color: Color(color is int ? color : 0xFFC89543),
      imageBytes: image is String ? base64Decode(image) : null,
      imageUrl: api.absoluteUrl(
        json['imageUrl'] is String ? json['imageUrl'] as String : null,
      ),
      isDraft: json['status'] != 'published',
      imageContentType: json['imageContentType'] is String
          ? json['imageContentType'] as String
          : 'image/jpeg',
    );
  }

  Future<void> _addCover() async {
    final design = await showCoverDesignForm(
      context,
      creator: WriterProfileScreen.currentUser.name,
    );
    if (design == null || !mounted) return;
    await _saveDesign(null, design);
  }

  Future<void> _editCover(CoverDesign current) async {
    final design = await showCoverDesignForm(
      context,
      creator: WriterProfileScreen.currentUser.name,
      design: current,
    );
    if (design == null || !mounted) return;
    await _saveDesign(current, design);
  }

  Future<void> _saveDesign(CoverDesign? previous, CoverDesign design) async {
    final api = ContentApi();
    try {
      final body = <String, dynamic>{
        'title': design.title,
        'creator': design.creator,
        'author': design.author,
        'year': design.year,
        'color': design.color.toARGB32(),
        'imageBase64': base64Encode(design.imageBytes!),
        'imageBase64ContentType': design.imageContentType,
        'status': design.isDraft ? 'draft' : 'published',
      };
      final response = previous == null || previous.id.isEmpty
          ? await api.post('/api/cover-designs', body)
          : await api.put(
              '/api/cover-designs/${Uri.encodeComponent(previous.id)}',
              body,
            );
      if (response is! Map<String, dynamic>) {
        throw const ContentApiException(
          'The backend returned an invalid design.',
        );
      }
      var saved = _designFromJson(response);
      if (!design.isDraft && saved.isDraft) {
        final published = await api.patch(
          '/api/cover-designs/${Uri.encodeComponent(saved.id)}/publish',
        );
        if (published is! Map<String, dynamic>) {
          throw const ContentApiException(
            'The backend returned an invalid design.',
          );
        }
        saved = _designFromJson(published);
      }
      if (!mounted) return;
      setState(() {
        if (previous != null) {
          _workspace.covers.removeWhere((item) => item.id == previous.id);
          _workspace.drafts.removeWhere((item) => item.id == previous.id);
        }
        (saved.isDraft ? _workspace.drafts : _workspace.covers).insert(
          0,
          saved,
        );
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save your design: $error')),
      );
    }
  }

  void _navigate(NovellyNavigationDestination destination) {
    handleNovellyNavigation(
      context: context,
      currentDestination: NovellyNavigationDestination.library,
      targetDestination: destination,
      coverDesigns: List.unmodifiable(_workspace.covers),
      coverDrafts: List.unmodifiable(_workspace.drafts),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_canManageDesigns) {
      return Scaffold(
        backgroundColor: _paper,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, color: _muted, size: 42),
                  const SizedBox(height: 12),
                  const Text(
                    'My Designs is only available to cover artists.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => const DiscoverScreen(),
                      ),
                    ),
                    child: const Text('Back to Discover'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ValueListenableBuilder<NovellyThemeData>(
      valueListenable: NovellyThemeController.instance,
      builder: (context, theme, child) {
        return Scaffold(
          backgroundColor: theme.paperColor,
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: theme.gradientColors,
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 600;
                final horizontalPadding = (constraints.maxWidth * .05).clamp(
                  compact ? 16.0 : 20.0,
                  38.0,
                );
                return Column(
                  children: [
                    NovellyTopBar(
                      theme: theme,
                      title: 'My Designs',
                      showBack: widget.showBack,
                      horizontalPadding: horizontalPadding,
                    ),
                    Expanded(
                      child: SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  horizontalPadding,
                                  14,
                                  horizontalPadding,
                                  0,
                                ),
                                child: Column(
                                  children: [
                                    _tabs(compact, theme),
                                    const SizedBox(height: 16),
                                    _portfolioHeaderRow(compact, theme),
                                    const SizedBox(height: 14),
                                    Expanded(
                                      child: RefreshIndicator(
                                        color: theme.accentGold,
                                        backgroundColor: theme.cardColor,
                                        onRefresh: _loadDesigns,
                                        child: _designGrid(
                                          compact,
                                          theme,
                                          _selectedDesigns,
                                          _selectedTab == 0
                                              ? 'No covers yet'
                                              : 'No drafts yet',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    _designCollectionCounter(theme),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                horizontalPadding,
                                compact ? 7 : 10,
                                horizontalPadding,
                                compact ? 8 : 10,
                              ),
                              child: NovellyBottomNavigation(
                                libraryLabel: 'My Designs',
                                libraryIcon: Icons.palette_outlined,
                                selectedDestination:
                                    NovellyNavigationDestination.library,
                                compact: compact,
                                onDestinationSelected: _navigate,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _portfolioHeaderRow(bool compact, NovellyThemeData theme) {
    final title = _selectedTab == 0 ? 'Cover Portfolio' : 'Cover Drafts';
    return Row(
      children: [
        Expanded(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 4,
                height: compact ? 20 : 22,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      theme.accentGold,
                      theme.isDark
                          ? theme.deepInkColor
                          : const Color(0xFF1A454F),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.inkColor,
                    fontFamily: 'Georgia',
                    fontSize: compact ? 17.5 : 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: theme.isDark
                        ? [const Color(0xFF1F535E), const Color(0xFF12343B)]
                        : [const Color(0xFFF9EBD0), const Color(0xFFEED39E)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: theme.accentGold.withValues(
                      alpha: theme.isDark ? 0.55 : 0.65,
                    ),
                    width: 0.9,
                  ),
                ),
                child: Text(
                  '${_selectedDesigns.length}',
                  style: TextStyle(
                    color: theme.isDark ? theme.accentGold : _ink,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _canManageDesigns ? _addCover : null,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 13 : 16,
                vertical: compact ? 8 : 9,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1F535E), Color(0xFF12343B)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: theme.accentGold.withValues(alpha: 0.55),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF12343B).withValues(alpha: 0.22),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, size: 17, color: theme.accentGold),
                  const SizedBox(width: 5),
                  const Text(
                    'Add Cover',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _designGrid(
    bool compact,
    NovellyThemeData theme,
    List<CoverDesign> designs,
    String emptyMessage,
  ) {
    if (designs.isEmpty) {
      return LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: box.maxHeight,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _selectedTab == 0
                        ? Icons.palette_outlined
                        : Icons.drafts_outlined,
                    color: theme.accentGold.withValues(alpha: 0.65),
                    size: compact ? 48 : 58,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    emptyMessage,
                    style: TextStyle(
                      color: theme.mutedColor,
                      fontSize: compact ? 15 : 18,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final gridWidth = constraints.maxWidth;
        final columns = bookGridColumnsForWidth(gridWidth);
        final spacing = compact ? 12.0 : 16.0;
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final aspectRatio = bookGridChildAspectRatio(
          gridWidth: gridWidth,
          columns: columns,
          crossAxisSpacing: spacing,
          textScaleFactor: textScale,
        );
        return GridView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 2, bottom: 8),
          itemCount: designs.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: spacing,
            mainAxisSpacing: compact ? 16 : 20,
            childAspectRatio: aspectRatio,
          ),
          itemBuilder: (context, index) {
            final design = designs[index];
            final subtitle =
                '${design.author}${design.year.isEmpty ? '' : ' · ${design.year}'}';
            return GestureDetector(
              onLongPress: _canManageDesigns
                  ? () => _showDesignOptions(design, theme)
                  : null,
              child: BookStoreCard(
                title: design.title,
                author: subtitle,
                imagePath: design.imageUrl,
                imageBytes: design.imageBytes,
                theme: theme,
                compact: compact,
                onTap: () {
                  if (_canManageDesigns) _editCover(design);
                },
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showDesignOptions(
    CoverDesign design,
    NovellyThemeData theme,
  ) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.mutedColor.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                design.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.inkColor,
                  fontFamily: 'Georgia',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(
                  Icons.edit_outlined,
                  color: theme.isDark
                      ? theme.accentGold
                      : const Color(0xFF1A454F),
                ),
                title: Text(
                  'Edit Cover',
                  style: TextStyle(
                    color: theme.inkColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => Navigator.pop(sheetContext, 'edit'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.red,
                ),
                title: const Text(
                  'Delete',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => Navigator.pop(sheetContext, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'edit') {
      await _editCover(design);
    } else if (choice == 'delete') {
      await _deleteDesign(design);
    }
  }

  Widget _designCollectionCounter(NovellyThemeData theme) {
    final dividerColor = theme.isDark
        ? const Color(0xFF1A454F).withValues(alpha: 0.4)
        : const Color(0xFF1A454F).withValues(alpha: 0.25);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: Divider(color: dividerColor)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.palette_outlined, size: 15, color: theme.accentGold),
              const SizedBox(width: 6),
              Text(
                '${_workspace.covers.length} Covers · ${_workspace.drafts.length} Drafts',
                style: TextStyle(
                  color: theme.isDark
                      ? theme.accentGold
                      : const Color(0xFF1A454F),
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
        Flexible(child: Divider(color: dividerColor)),
      ],
    );
  }

  Future<void> _deleteDesign(CoverDesign design) async {
    try {
      await ContentApi().delete(
        '/api/cover-designs/${Uri.encodeComponent(design.id)}',
      );
      if (mounted) {
        setState(() {
          _workspace.covers.removeWhere((item) => item.id == design.id);
          _workspace.drafts.removeWhere((item) => item.id == design.id);
        });
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete the design: $error')),
      );
    }
  }

  Widget _tabs(bool compact, NovellyThemeData theme) => Column(
    children: [
      Row(
        children: [
          for (var index = 0; index < 2; index++)
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _selectedTab = index),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: compact ? 10 : 12),
                  child: Text(
                    index == 0 ? 'All Covers' : 'Drafts',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _selectedTab == index
                          ? theme.inkColor
                          : theme.mutedColor,
                      fontSize: compact ? 16 : 18,
                      fontWeight: _selectedTab == index
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      SizedBox(
        height: 2,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: theme.lineColor)),
            Align(
              alignment: _selectedTab == 0
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: .5,
                child: Center(
                  child: FractionallySizedBox(
                    widthFactor: 0.48,
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: theme.inkColor,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
