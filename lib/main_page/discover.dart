import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../cover/cover_artist_profile.dart';
import '../cover/cover_artist_directory.dart';
import '../cover/cover_design.dart';
import '../theme/theme_controller.dart';
import '../widgets/boi_mela_banner.dart';
import '../services/book_api.dart';
import '../widgets/skeleton.dart';
import '../services/content_api.dart';
import '../services/social_api.dart';
import '../services/local_search_cache.dart';
import '../widgets/book_store_card.dart';
import '../widgets/novelly_top_bar.dart';
import 'book_detail.dart';
import 'discover_book.dart';
import 'novelly_bottom_navigation.dart';
import 'writer_profile.dart';
import '../publisher/publisher._directory.dart';
import '../publisher/publisher_profile.dart';

const Color _muted = Color(0xFF777873);
// Authentic Boi Mela green/teal accent matching #1a454f
const Color _boiMelaGreen = Color(0xFF1A454F);
const Color _deepTealInk = Color(0xFF12343B);

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({
    super.key,
    this.books = const [],
    this.publishers = const [],
    this.coverArtists = const [],
    this.coverDesigns = const [],
    this.coverDrafts = const [],
    this.initialTab = 0,
  });

  final List<DiscoverBook> books;
  final List<PublisherEntry> publishers;
  final List<WriterProfile> coverArtists;
  final List<CoverDesign> coverDesigns;
  final List<CoverDesign> coverDrafts;
  final int initialTab;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _query = '';
  String _selectedFilter = 'All';
  late int _selectedTab;
  List<DiscoverBook> _remoteBooks = const [];
  List<DiscoverBook> _followingBooks = const [];
  List<PublisherEntry> _remotePublishers = const [];
  List<WriterProfile> _remoteCoverArtists = const [];

  final List<String> _quickFilterChips = const [
    'All',
    'Following',
    'Humayun Ahmed',
    'Boi Mela Bestsellers',
    'Sci-Fi & Thrillers',
    'Calligraphy Art',
    'Classic Literature',
    'Poetry',
  ];

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _showCachedContent();
    _loadRemoteContent();
    _loadFollowingFeed();
  }

  DiscoverBook _discoverBookFrom(RemoteBook book) => DiscoverBook(
    id: book.id,
    creatorUid: book.creatorUid,
    title: book.title,
    author: book.authorName.isEmpty ? 'Unknown author' : book.authorName,
    rating: book.ratingCount > 0
        ? book.ratingAverage.toStringAsFixed(1)
        : 'New',
    reviewCount: book.ratingCount,
    reviewable: true,
    genre: book.genre ?? '',
    description: book.description,
    pageCount: book.pageCount,
    isbn: book.isbn,
    publication: book.publication,
    goodreadsLink: book.goodreadsLink,
    imageUrl: book.imageUrl,
    price: book.price,
  );

  Future<void> _loadFollowingFeed() async {
    try {
      final feed = await SocialApi().fetchFeed();
      if (!mounted) return;
      setState(() => _followingBooks = feed.map(_discoverBookFrom).toList());
    } catch (error) {
      debugPrint('Could not load following feed: $error');
    }
  }

  bool _loadingContent = true;

  /// Shows what the last visit downloaded straight away (no empty screen).
  void _showCachedContent() {
    final books = BookApi().cachedAllBooks();
    final publisherBooks = ContentApi.cached('/api/publisher-books');
    final publishers = ContentApi.cached('/api/profiles?role=Publisher');
    final coverArtists = ContentApi.cached('/api/profiles?role=Cover%20Artist');
    if (books == null ||
        publisherBooks is! List ||
        publishers is! List ||
        coverArtists is! List) {
      return;
    }
    _assignContent([books, publisherBooks, publishers, coverArtists]);
    _loadingContent = false;
  }

  Future<void> _loadRemoteContent() async {
    try {
      final values = await Future.wait<Object?>([
        BookApi().fetchAllBooks(),
        ContentApi().get('/api/publisher-books'),
        ContentApi().get('/api/profiles?role=Publisher'),
        ContentApi().get('/api/profiles?role=Cover%20Artist'),
      ]);
      if (!mounted) return;
      setState(() {
        _assignContent(values);
        _loadingContent = false;
      });
    } catch (error) {
      debugPrint('Could not load public content: $error');
      if (!mounted) return;
      setState(() => _loadingContent = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load public content: $error')),
      );
    }
  }

  Future<void> _refreshContent() async {
    await Future.wait<void>([
      _loadRemoteContent(),
      if (_selectedFilter == 'Following') _loadFollowingFeed(),
    ]);
  }

  void _assignContent(List<Object?> values) {
        final writerBooks = values[0] as List<RemoteBook>;
        final publisherBooks = values[1] as List;
        _remoteBooks = [
          ...writerBooks.map(_discoverBookFrom),
          ...publisherBooks.whereType<Map<String, dynamic>>().map(
            (book) => DiscoverBook(
              id: book['id'] is String ? book['id'] as String : null,
              creatorUid: book['creatorUid'] is String
                  ? book['creatorUid'] as String
                  : null,
              title: book['title'] is String ? book['title'] as String : '',
              author: book['author'] is String
                  ? book['author'] as String
                  : 'Unknown author',
              rating: 'New',
              genre: book['genre'] is String ? book['genre'] as String : '',
              description: book['description'] is String
                  ? book['description'] as String
                  : '',
              pageCount: int.tryParse(
                book['pageCount'] is String ? book['pageCount'] as String : '',
              ),
              isbn: book['isbn'] is String ? book['isbn'] as String : null,
              publication: book['publication'] is String
                  ? book['publication'] as String
                  : null,
              goodreadsLink: book['goodreadsLink'] is String
                  ? book['goodreadsLink'] as String
                  : null,
              imageUrl: book['imageUrl'] is String
                  ? book['imageUrl'] as String
                  : null,
              price: book['price'] is num
                  ? '৳${(book['price'] as num).toStringAsFixed((book['price'] as num) % 1 == 0 ? 0 : 2)}'
                  : (book['price'] is String &&
                            (book['price'] as String).trim().isNotEmpty
                        ? (book['price'] as String).trim()
                        : null),
            ),
          ),
        ];
        final publishers = values[2] as List;
        _remotePublishers = publishers
            .whereType<Map<String, dynamic>>()
            .map(PublisherEntry.fromJson)
            .toList();
        final coverArtists = values[3] as List;
        _remoteCoverArtists = coverArtists
            .whereType<Map<String, dynamic>>()
            .map(WriterProfile.fromJson)
            .toList();
  }

  List<int> get _visibleTabIds =>
      WriterProfileScreen.currentUser.isWriter ||
          WriterProfileScreen.currentUser.isPublisher ||
          WriterProfileScreen.currentUser.isCoverArtist
      ? [0, 1, 2]
      : [0, 2];

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<DiscoverBook> get _visibleBooks {
    final query = _query.trim().toLowerCase();
    List<DiscoverBook> filtered = _selectedFilter == 'Following'
        ? [..._followingBooks]
        : [...widget.books, ..._remoteBooks];

    if (_selectedFilter == 'Humayun Ahmed') {
      filtered = filtered
          .where((b) => b.author.contains('Humayun Ahmed'))
          .toList();
    } else if (_selectedFilter == 'Boi Mela Bestsellers') {
      filtered = filtered
          .where(
            (b) =>
                double.tryParse(b.rating) != null &&
                double.parse(b.rating) >= 4.8,
          )
          .toList();
    } else if (_selectedFilter == 'Sci-Fi & Thrillers') {
      filtered = filtered
          .where(
            (b) =>
                b.genre.contains('Young Adult') || b.genre.contains('Mystery'),
          )
          .toList();
    } else if (_selectedFilter == 'Calligraphy Art') {
      filtered = filtered
          .where(
            (b) => b.genre.contains('Poetry') || b.genre.contains('Classic'),
          )
          .toList();
    } else if (_selectedFilter == 'Classic Literature') {
      filtered = filtered
          .where(
            (b) => b.genre.contains('Classic') || b.genre.contains('Literary'),
          )
          .toList();
    } else if (_selectedFilter == 'Poetry') {
      filtered = filtered.where((b) => b.genre.contains('Poetry')).toList();
    }

    if (query.isEmpty) return filtered;

    LocalSearchCacheManager.instance.addRecentSearch(query);
    return filtered
        .where(
          (book) =>
              book.title.toLowerCase().contains(query) ||
              book.author.toLowerCase().contains(query) ||
              book.genre.toLowerCase().contains(query),
        )
        .toList();
  }

  void _openBook(DiscoverBook book) {
    HapticFeedback.lightImpact();
    final rating = double.tryParse(book.rating) ?? 0;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookDetailScreen(
          book: BookDetail(
            title: book.title,
            author: book.author,
            id: book.reviewable ? book.id : null,
            isPublished: book.reviewable,
            reviewCount: book.reviewable ? book.reviewCount : null,
            rating: rating,
            pageCount: book.pageCount,
            genres: [book.genre],
            description: book.description,
            coverImagePath: book.imageUrl,
            creatorUid: book.creatorUid,
            isbn: book.isbn,
            publication: book.publication,
            goodreadsLink: book.goodreadsLink,
            reviews: const [],
          ),
        ),
      ),
    );
  }

  void _openPublisher(PublisherEntry publisher) {
    HapticFeedback.lightImpact();
    final profileData = {
      ...publisher.profileDetails,
      'name': publisher.profileDetails['name'] ?? publisher.name,
      'uid': publisher.profileDetails['uid'] ?? publisher.accountId,
    };
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PublisherProfileScreen(
          profile: PublisherProfile.fromJson(profileData),
        ),
      ),
    );
  }

  void _navigate(NovellyNavigationDestination destination) {
    handleNovellyNavigation(
      context: context,
      currentDestination: NovellyNavigationDestination.discover,
      targetDestination: destination,
      coverDesigns: widget.coverDesigns,
      coverDrafts: widget.coverDrafts,
    );
  }

  @override
  Widget build(BuildContext context) {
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
                final mobile = constraints.maxWidth < 600;
                final horizontalPadding = (constraints.maxWidth * 0.05).clamp(
                  mobile ? 16.0 : 20.0,
                  38.0,
                );
                final titleSize = mobile
                    ? (constraints.maxWidth * 0.075).clamp(29.0, 34.0)
                    : (constraints.maxWidth * 0.062).clamp(36.0, 48.0);
                return Column(
                  children: [
                    NovellyTopBar(
                      theme: theme,
                      title: 'Novelly',
                      titleFontSize: titleSize,
                      titleLetterSpacing: -2.2,
                      horizontalPadding: horizontalPadding,
                      topPadding: mobile ? 8 : 12,
                      bottomPadding: mobile ? 10 : 12,
                    ),
                    Expanded(
                      child: SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                horizontalPadding,
                                mobile ? 8 : 14,
                                horizontalPadding,
                                0,
                              ),
                              child: _buildTabs(mobile, theme),
                            ),
                            Expanded(
                        child: NestedScrollView(
                          controller: _scrollController,
                          floatHeaderSlivers: true,
                          headerSliverBuilder: (context, innerBoxIsScrolled) {
                            final searchHeight = mobile ? 44.0 : 50.0;
                            final topGap = mobile ? 12.0 : 16.0;
                            final midGap = mobile ? 10.0 : 14.0;
                            final chipsBlock = _selectedTab == 0
                                ? 40.0 + (mobile ? 10.0 : 14.0)
                                : 10.0;
                            final toolbarHeight =
                                topGap + searchHeight + midGap + chipsBlock;
                            return [
                              SliverAppBar(
                                primary: false,
                                floating: true,
                                snap: true,
                                pinned: false,
                                automaticallyImplyLeading: false,
                                backgroundColor: theme.paperColor,
                                surfaceTintColor: Colors.transparent,
                                elevation: 0,
                                scrolledUnderElevation: 0,
                                toolbarHeight: toolbarHeight,
                                titleSpacing: horizontalPadding,
                                title: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(height: topGap),
                                    _buildSearchField(mobile, theme),
                                    SizedBox(height: midGap),
                                    if (_selectedTab == 0) ...[
                                      _buildQuickFilterChips(theme),
                                      SizedBox(height: mobile ? 10 : 14),
                                    ],
                                  ],
                                ),
                              ),
                            ];
                          },
                          body: RefreshIndicator(
                            color: theme.accentGold,
                            backgroundColor: theme.cardColor,
                            onRefresh: _refreshContent,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: KeyedSubtree(
                                key: ValueKey<int>(_selectedTab),
                                child: _selectedTab == 0
                                    ? _buildBookResultsWithBanner(
                                        constraints.maxWidth,
                                        horizontalPadding,
                                        theme,
                                      )
                                    : _selectedTab == 1
                                    ? PublisherDirectoryView(
                                        publishers: [
                                          ...widget.publishers,
                                          ..._remotePublishers,
                                        ],
                                        query: _query,
                                        onPublisherTap: _openPublisher,
                                        horizontalPadding: horizontalPadding,
                                      )
                                    : CoverArtistDirectoryView(
                                        coverArtists: [
                                          ...widget.coverArtists,
                                          ..._remoteCoverArtists,
                                        ],
                                        query: _query,
                                        onCoverArtistTap: _openCoverArtist,
                                        horizontalPadding: horizontalPadding,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          mobile ? 7 : 10,
                          horizontalPadding,
                          mobile ? 8 : 10,
                        ),
                        child: _buildBottomNavigation(mobile),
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

  void _openCoverArtist(WriterProfile artist) {
    HapticFeedback.lightImpact();
    final currentUser = WriterProfileScreen.currentUser;
    final isCurrentUser =
        currentUser.isCoverArtist &&
        (artist.accountId.isNotEmpty
            ? artist.accountId == currentUser.accountId
            : artist.name == currentUser.name);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CoverArtistProfileScreen(
          profile: artist,
          isCurrentUser: isCurrentUser,
          covers: isCurrentUser ? widget.coverDesigns : const [],
          drafts: isCurrentUser ? widget.coverDrafts : const [],
          books: widget.books,
          publishers: widget.publishers,
          coverArtists: widget.coverArtists,
        ),
      ),
    );
  }

  Widget _buildTabs(bool mobile, NovellyThemeData theme) {
    const allLabels = ['Books', 'Publishers', 'Covers'];
    final tabIds = _visibleTabIds;
    return SizedBox(
      height: mobile ? 48 : 57,
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: List.generate(tabIds.length, (position) {
                final tabId = tabIds[position];
                final selected = _selectedTab == tabId;
                return Expanded(
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedTab = tabId);
                    },
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: TextStyle(
                          color: selected ? theme.inkColor : theme.mutedColor,
                          fontSize: mobile ? 19 : 23,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                        child: Text(allLabels[tabId]),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          SizedBox(
            height: 2,
            child: Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: theme.lineColor)),
                Row(
                  children: List.generate(tabIds.length, (position) {
                    final tabId = tabIds[position];
                    final selected = _selectedTab == tabId;
                    return Expanded(
                      child: Center(
                        child: selected
                            ? FractionallySizedBox(
                                widthFactor: tabIds.length == 2 ? 0.44 : 0.48,
                                child: Container(
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: theme.inkColor,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField(bool mobile, NovellyThemeData theme) {
    return Container(
      height: mobile ? 44 : 50,
      decoration: BoxDecoration(
        color: theme.isDark ? const Color(0xFF11262B) : const Color(0xFFFAFBFB),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: theme.isDark
              ? _boiMelaGreen.withValues(alpha: 0.5)
              : _boiMelaGreen.withValues(alpha: 0.22),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.isDark
                ? Colors.black.withValues(alpha: 0.25)
                : _boiMelaGreen.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _query = value),
        onSubmitted: (_) => _loadRemoteContent(),
        textAlignVertical: TextAlignVertical.center,
        style: TextStyle(
          color: theme.isDark ? Colors.white : _deepTealInk,
          fontSize: mobile ? 15 : 17,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: _selectedTab == 0
              ? 'Search books, authors, genres...'
              : 'Search ${_selectedTab == 1 ? 'publishers' : 'covers'}...',
          hintStyle: TextStyle(
            color: theme.mutedColor.withValues(alpha: 0.8),
            fontSize: mobile ? 14.5 : 16.5,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: theme.isDark ? theme.accentGold : _boiMelaGreen,
            size: mobile ? 20 : 23,
          ),
          filled: true,
          fillColor: Colors.transparent,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 10,
            horizontal: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildQuickFilterChips(NovellyThemeData theme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _quickFilterChips.map((chip) {
          final selected = _selectedFilter == chip;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() => _selectedFilter = chip);
                if (chip == 'Following') _loadFollowingFeed();
              },
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7.5,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? _boiMelaGreen
                      : (theme.isDark
                            ? const Color(0xFF11262B)
                            : const Color(0xFFF0F5F6)),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? _deepTealInk
                        : (theme.isDark
                              ? _boiMelaGreen.withValues(alpha: 0.5)
                              : _boiMelaGreen.withValues(alpha: 0.2)),
                    width: selected ? 1.5 : 1,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: _boiMelaGreen.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  chip,
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : (theme.isDark
                              ? const Color(0xFFD2E3E8)
                              : _deepTealInk),
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBookResultsWithBanner(
    double availableWidth,
    double horizontalPadding,
    NovellyThemeData theme,
  ) {
    final books = _visibleBooks;
    final showCategorySections =
        _selectedFilter == 'All' && _query.trim().isEmpty;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 12),
      children: [
        BoiMelaBannerWidget(
          onStallTap: (publisherName) {
            HapticFeedback.lightImpact();
            setState(() {
              _query = publisherName;
              _searchController.text = publisherName;
            });
          },
        ),
        if (books.isEmpty && _loadingContent && _selectedFilter != 'Following')
          SkeletonBookGrid(
            columns: bookGridColumnsForWidth(availableWidth),
            aspectRatio: 0.52,
          )
        else if (books.isEmpty)
          _buildEmptySection(
            _selectedFilter == 'Following'
                ? 'Follow writers to see their new books here'
                : 'No books found',
          )
        else if (showCategorySections)
          _buildCategorySections(
            books,
            availableWidth,
            horizontalPadding,
            theme,
          )
        else
          _buildBookGrid(
            books,
            availableWidth - horizontalPadding * 2,
            theme,
          ),
      ],
    );
  }

  List<_BookCategorySection> _groupBooksIntoSections(
    List<DiscoverBook> books,
  ) {
    final sections = <_BookCategorySection>[
      _BookCategorySection(title: 'New Books', books: books),
    ];

    final byGenre = <String, List<DiscoverBook>>{};
    for (final book in books) {
      final genre = book.genre.trim();
      if (genre.isEmpty) continue;
      byGenre.putIfAbsent(genre, () => []).add(book);
    }

    if (byGenre.length > 1 ||
        (byGenre.length == 1 && byGenre.values.first.length < books.length)) {
      for (final entry in byGenre.entries) {
        sections.add(
          _BookCategorySection(title: entry.key, books: entry.value),
        );
      }
    }

    return sections;
  }

  void _openCategorySeeAll(String title, List<DiscoverBook> books) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryBooksScreen(
          title: title,
          books: books,
          onBookTap: _openBook,
        ),
      ),
    );
  }

  Widget _buildCategorySections(
    List<DiscoverBook> books,
    double availableWidth,
    double horizontalPadding,
    NovellyThemeData theme,
  ) {
    final sections = _groupBooksIntoSections(books);
    final mobile = availableWidth < 600;
    final contentWidth = availableWidth - horizontalPadding * 2;
    final cardWidth = mobile
        ? ((contentWidth - 24) / 2.75).clamp(96.0, 140.0)
        : 146.0;
    final textScaler = MediaQuery.textScalerOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < sections.length; i++) ...[
          if (i > 0) SizedBox(height: mobile ? 6 : 10),
          _buildSectionHeader(
            title: sections[i].title,
            theme: theme,
            mobile: mobile,
            onSeeAll: () =>
                _openCategorySeeAll(sections[i].title, sections[i].books),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: bookCardListHeight(
              cardWidth: cardWidth,
              textScaler: textScaler,
              compact: mobile,
              showPrice: sections[i].books.any(
                (b) => b.price != null && b.price!.trim().isNotEmpty,
              ),
            ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: sections[i].books.length,
              separatorBuilder: (_, _) => SizedBox(width: mobile ? 12 : 16),
              itemBuilder: (context, index) {
                final book = sections[i].books[index];
                return SizedBox(
                  width: cardWidth,
                  child: BookStoreCard(
                    title: book.title,
                    author: book.author,
                    price: book.price,
                    imagePath: book.imageUrl,
                    theme: theme,
                    compact: mobile,
                    onTap: () => _openBook(book),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required NovellyThemeData theme,
    required bool mobile,
    required VoidCallback onSeeAll,
  }) {
    return Row(
      children: [
        Container(
          width: 4,
          height: mobile ? 20 : 22,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                theme.accentGold,
                theme.isDark ? theme.deepInkColor : _boiMelaGreen,
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.isDark ? Colors.white : _deepTealInk,
              fontFamily: 'Georgia',
              fontSize: mobile ? 18.5 : 21.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: theme.isDark
                      ? [const Color(0xFF1F535E), const Color(0xFF12343B)]
                      : [const Color(0xFFF9EBD0), const Color(0xFFEED39E)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: theme.accentGold.withValues(
                    alpha: theme.isDark ? 0.55 : 0.65,
                  ),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.accentGold.withValues(
                      alpha: theme.isDark ? 0.16 : 0.18,
                    ),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'See All',
                    style: TextStyle(
                      color: theme.isDark ? theme.accentGold : _deepTealInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 13,
                    color: theme.isDark ? theme.accentGold : _deepTealInk,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBookGrid(
    List<DiscoverBook> books,
    double gridWidth,
    NovellyThemeData theme,
  ) {
    final mobile = gridWidth < 600;
    final columns = bookGridColumnsForWidth(gridWidth);
    final spacing = mobile ? 12.0 : 16.0;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final hasAnyPrice = books.any(
      (b) => b.price != null && b.price!.trim().isNotEmpty,
    );
    final aspectRatio = bookGridChildAspectRatio(
      gridWidth: gridWidth,
      columns: columns,
      crossAxisSpacing: spacing,
      textScaleFactor: textScale,
      showPrice: hasAnyPrice,
    );

    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: spacing,
        mainAxisSpacing: mobile ? 16 : 20,
        childAspectRatio: aspectRatio,
      ),
      itemCount: books.length,
      itemBuilder: (context, index) {
        final book = books[index];
        return BookStoreCard(
          title: book.title,
          author: book.author,
          price: book.price,
          imagePath: book.imageUrl,
          theme: theme,
          compact: mobile,
          onTap: () => _openBook(book),
        );
      },
    );
  }

  Widget _buildEmptySection(String title) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(title, style: const TextStyle(color: _muted, fontSize: 17)),
      ),
    );
  }

  Widget _buildBottomNavigation(bool mobile) {
    final account = WriterProfileScreen.currentUser;
    return NovellyBottomNavigation(
      libraryLabel: account.isCoverArtist
          ? 'My Designs'
          : account.isPublisher
          ? 'My Publishing'
          : 'My Book',
      libraryIcon: account.isCoverArtist
          ? Icons.palette_outlined
          : Icons.menu_book_outlined,
      selectedDestination: NovellyNavigationDestination.discover,
      compact: mobile,
      onDestinationSelected: _navigate,
    );
  }
}

class _BookCategorySection {
  const _BookCategorySection({required this.title, required this.books});

  final String title;
  final List<DiscoverBook> books;
}

/// Full-screen 3-column (responsive) grid listing for a book category,
/// opened via the "See All" button on a horizontal section.
class CategoryBooksScreen extends StatefulWidget {
  const CategoryBooksScreen({
    super.key,
    required this.title,
    required this.books,
    required this.onBookTap,
  });

  final String title;
  final List<DiscoverBook> books;
  final ValueChanged<DiscoverBook> onBookTap;

  @override
  State<CategoryBooksScreen> createState() => _CategoryBooksScreenState();
}

class _CategoryBooksScreenState extends State<CategoryBooksScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<DiscoverBook> get _filteredBooks {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.books;
    return widget.books
        .where(
          (b) =>
              b.title.toLowerCase().contains(q) ||
              b.author.toLowerCase().contains(q) ||
              b.genre.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<NovellyThemeData>(
      valueListenable: NovellyThemeController.instance,
      builder: (context, theme, _) {
        final books = _filteredBooks;
        return Scaffold(
          backgroundColor: theme.paperColor,
          appBar: AppBar(
            backgroundColor: theme.isDark
                ? const Color(0xFF11262B)
                : _boiMelaGreen,
            foregroundColor: Colors.white,
            elevation: 0,
            title: _searching
                ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (value) => setState(() => _query = value),
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    cursorColor: Colors.white,
                    decoration: const InputDecoration(
                      hintText: 'Search in category...',
                      hintStyle: TextStyle(color: Colors.white70),
                      border: InputBorder.none,
                    ),
                  )
                : Text(
                    widget.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
            actions: [
              IconButton(
                tooltip: _searching ? 'Close search' : 'Search',
                onPressed: () {
                  setState(() {
                    _searching = !_searching;
                    if (!_searching) {
                      _query = '';
                      _searchController.clear();
                    }
                  });
                },
                icon: Icon(
                  _searching ? Icons.close_rounded : Icons.search_rounded,
                ),
              ),
            ],
          ),
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: theme.gradientColors,
              ),
            ),
            child: books.isEmpty
                ? Center(
                    child: Text(
                      'No books found',
                      style: TextStyle(color: theme.mutedColor, fontSize: 16),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final mobile = constraints.maxWidth < 600;
                      final padding = mobile ? 14.0 : 20.0;
                      final gridWidth = constraints.maxWidth - padding * 2;
                      final columns = bookGridColumnsForWidth(gridWidth);
                      final spacing = mobile ? 12.0 : 16.0;
                      final textScale = MediaQuery.textScalerOf(
                        context,
                      ).scale(1.0);
                      final hasAnyPrice = books.any(
                        (b) => b.price != null && b.price!.trim().isNotEmpty,
                      );
                      final aspectRatio = bookGridChildAspectRatio(
                        gridWidth: gridWidth,
                        columns: columns,
                        crossAxisSpacing: spacing,
                        textScaleFactor: textScale,
                        showPrice: hasAnyPrice,
                      );

                      return GridView.builder(
                        padding: EdgeInsets.fromLTRB(
                          padding,
                          16,
                          padding,
                          24,
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: spacing,
                          mainAxisSpacing: mobile ? 16 : 20,
                          childAspectRatio: aspectRatio,
                        ),
                        itemCount: books.length,
                        itemBuilder: (context, index) {
                          final book = books[index];
                          return BookStoreCard(
                            title: book.title,
                            author: book.author,
                            price: book.price,
                            imagePath: book.imageUrl,
                            theme: theme,
                            compact: mobile,
                            onTap: () => widget.onBookTap(book),
                          );
                        },
                      );
                    },
                  ),
          ),
        );
      },
    );
  }
}
