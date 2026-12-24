import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../logout_confirmation.dart';
import '../Splash,login,register/login.dart';
import '../auth/auth_service.dart';
import '../chat/direct_chat.dart';
import '../main_page/book_detail.dart';
import '../main_page/novelly_bottom_navigation.dart';
import '../main_page/writer_profile.dart';
import '../cover/commissions_screen.dart';
import '../services/content_api.dart';
import '../services/social_api.dart';
import '../social/linked_profile.dart';
import '../social/social_widgets.dart';
import '../theme/theme_controller.dart';
import '../widgets/book_store_card.dart';
import '../widgets/image_provider_for_path.dart';
import '../widgets/novelly_top_bar.dart';

const Color _ink = Color(0xFF173B43);
const Color _boiMelaGreen = Color(0xFF1A454F);
const Color _deepTealInk = Color(0xFF12343B);
const Color _gold = Color(0xFFC89543);
const Color _muted = Color(0xFF6E787A);
const Color _paper = Color(0xFFFAF7F2);
const Color _line = Color(0x1F173B43);

@immutable
class PublisherProfile {
  const PublisherProfile({
    required this.name,
    this.accountId = '',
    this.publishedBookCount = 0,
    this.imagePath,
    this.writersWorkedWith = const [],
    this.writerProfiles = const [],
    this.books = const [],
    this.description = '',
    this.genresPublished = '',
    this.bookFairParticipation = '',
    this.publishingModel = '',
    this.printOnDemand = '',
    this.manuscriptSubmissionGuidelines = '',
    this.manuscriptFeedbackTime = '',
    this.averageBookPublishingTime = '',
    this.inHouseEditorialTeam = '',
    this.isbnSupport = '',
    this.authorRoyaltyTerms = '',
    this.royaltyModel = '',
    this.salesReportsForAuthors = '',
    this.complimentaryCopies = '',
    this.contractDuration = '',
  });

  factory PublisherProfile.fromJson(Map<String, dynamic> json) {
    final publisherData = json['publisherProfile'];
    final data = publisherData is Map<String, dynamic>
        ? publisherData
        : const <String, dynamic>{};
    String text(String key) => data[key] is String ? data[key] as String : '';
    return PublisherProfile(
      name: json['name'] is String ? json['name'] as String : 'Publisher',
      accountId: json['uid'] is String ? json['uid'] as String : '',
      publishedBookCount: json['publishedBookCount'] is int
          ? json['publishedBookCount'] as int
          : 0,
      imagePath: data['imageUrl'] is String ? data['imageUrl'] as String : null,
      writersWorkedWith: data['writersWorkedWith'] is List
          ? (data['writersWorkedWith'] as List).whereType<String>().toList()
          : const [],
      description: text('description'),
      genresPublished: text('genresPublished'),
      bookFairParticipation: text('bookFairParticipation'),
      publishingModel: text('publishingModel'),
      printOnDemand: text('printOnDemand'),
      manuscriptSubmissionGuidelines: text('manuscriptSubmissionGuidelines'),
      manuscriptFeedbackTime: text('manuscriptFeedbackTime'),
      averageBookPublishingTime: text('averageBookPublishingTime'),
      inHouseEditorialTeam: text('inHouseEditorialTeam'),
      isbnSupport: text('isbnSupport'),
      authorRoyaltyTerms: text('authorRoyaltyTerms'),
      royaltyModel: text('royaltyModel'),
      salesReportsForAuthors: text('salesReportsForAuthors'),
      complimentaryCopies: text('complimentaryCopies'),
      contractDuration: text('contractDuration'),
    );
  }

  factory PublisherProfile.preview({
    required String name,
    required int publishedBookCount,
    String accountId = '',
    String? imagePath,
  }) => PublisherProfile(
    name: name,
    accountId: accountId,
    publishedBookCount: publishedBookCount,
    imagePath: imagePath,
  );

  final String name;
  final String accountId;
  final int publishedBookCount;
  final String? imagePath;
  final List<String> writersWorkedWith;
  final List<WriterProfile> writerProfiles;
  final List<PublisherBook> books;
  final String description;
  final String genresPublished;
  final String bookFairParticipation;
  final String publishingModel;
  final String printOnDemand;
  final String manuscriptSubmissionGuidelines;
  final String manuscriptFeedbackTime;
  final String averageBookPublishingTime;
  final String inHouseEditorialTeam;
  final String isbnSupport;
  final String authorRoyaltyTerms;
  final String royaltyModel;
  final String salesReportsForAuthors;
  final String complimentaryCopies;
  final String contractDuration;

  PublisherProfile withPublicationData({
    required List<String> writersWorkedWith,
    required List<WriterProfile> writerProfiles,
    required List<PublisherBook> books,
  }) => PublisherProfile(
    name: name,
    accountId: accountId,
    publishedBookCount: books.length,
    imagePath: imagePath,
    writersWorkedWith: List.unmodifiable(writersWorkedWith),
    writerProfiles: List.unmodifiable(writerProfiles),
    books: List.unmodifiable(books),
    description: description,
    genresPublished: genresPublished,
    bookFairParticipation: bookFairParticipation,
    publishingModel: publishingModel,
    printOnDemand: printOnDemand,
    manuscriptSubmissionGuidelines: manuscriptSubmissionGuidelines,
    manuscriptFeedbackTime: manuscriptFeedbackTime,
    averageBookPublishingTime: averageBookPublishingTime,
    inHouseEditorialTeam: inHouseEditorialTeam,
    isbnSupport: isbnSupport,
    authorRoyaltyTerms: authorRoyaltyTerms,
    royaltyModel: royaltyModel,
    salesReportsForAuthors: salesReportsForAuthors,
    complimentaryCopies: complimentaryCopies,
    contractDuration: contractDuration,
  );
}

@immutable
class PublisherBook {
  const PublisherBook({
    required this.title,
    required this.year,
    this.author = '',
    this.imagePath,
    this.detail,
  });

  final String title;
  final String year;
  final String author;
  final String? imagePath;

  /// Opens the book details page when the book is tapped.
  final BookDetail? detail;
}

class PublisherProfileScreen extends StatefulWidget {
  static PublisherProfile? currentUser;

  const PublisherProfileScreen({
    this.profile,
    this.isCurrentUser = false,
    super.key,
  });

  final PublisherProfile? profile;
  final bool isCurrentUser;

  @override
  State<PublisherProfileScreen> createState() => _PublisherProfileScreenState();
}

class _PublisherProfileScreenState extends State<PublisherProfileScreen> {
  late PublisherProfile _profile = widget.isCurrentUser
      ? PublisherProfileScreen.currentUser ??
            widget.profile ??
            const PublisherProfile(name: 'Publisher')
      : widget.profile ?? const PublisherProfile(name: 'Publisher');
  bool _expanded = false;

  List<WriterProfile> get _displayWriters => _profile.writerProfiles.isNotEmpty
      ? _profile.writerProfiles
      : _profile.writersWorkedWith
            .map((name) => WriterProfile(name: name))
            .toList();

  @override
  void initState() {
    super.initState();
    if (_profile.accountId.isNotEmpty) _loadPublisherBooks();
  }

  Future<void> _loadPublisherBooks() async {
    try {
      final api = ContentApi();
      final result = await api.get(
        '/api/publisher-books?ownerUid=${Uri.encodeQueryComponent(_profile.accountId)}',
      );
      if (result is! List) {
        throw const ContentApiException(
          'The backend returned an invalid publisher book list.',
        );
      }
      final ownBooks = result.whereType<Map<String, dynamic>>().map((json) {
        String text(String key) => json[key] is String ? json[key] as String : '';
        final imageUrl = json['imageUrl'] is String
            ? api.absoluteUrl(json['imageUrl'] as String)
            : null;
        final pages = int.tryParse(text('pageCount'));
        return PublisherBook(
          title: text('title'),
          year: text('year'),
          author: text('author'),
          imagePath: imageUrl,
          detail: BookDetail(
            title: text('title'),
            author: text('author').isEmpty ? 'Unknown author' : text('author'),
            rating: 0,
            creatorUid: text('authorUid').isEmpty ? null : text('authorUid'),
            isPublished: true,
            pageCount: pages,
            genres: text('genre').isEmpty ? const [] : [text('genre')],
            description: text('description'),
            coverImagePath: imageUrl,
            isbn: text('isbn').isEmpty ? null : text('isbn'),
            publication: text('publication').isEmpty
                ? (text('publisherName').isEmpty ? null : text('publisherName'))
                : text('publication'),
            goodreadsLink: text('goodreadsLink').isEmpty
                ? null
                : text('goodreadsLink'),
            reviews: const [],
          ),
        );
      }).toList();
      // Books writers published naming this publisher, and those writers,
      // are linked automatically by the backend.
      var linkedBooks = const <LinkedBook>[];
      var linkedWriters = const <LinkedProfile>[];
      try {
        final detail = await api.get(
          '/api/profiles/${Uri.encodeComponent(_profile.accountId)}',
        );
        if (detail is Map<String, dynamic>) {
          linkedBooks = parseLinkedBooks(detail['linkedBooks']);
          linkedWriters = parseLinkedProfiles(detail['workedWith'])
              .where((p) => p.role == 'Writer' || p.role == 'Writer and Publisher')
              .toList();
        }
      } catch (_) {
        // Linked data is a bonus; the publisher's own list still shows.
      }
      String bookKey(String title, String author) =>
          '${title.trim().toLowerCase()}|${author.trim().toLowerCase()}';
      final seenBooks = ownBooks.map((b) => bookKey(b.title, b.author)).toSet();
      final books = [
        ...ownBooks,
        for (final linked in linkedBooks)
          if (seenBooks.add(bookKey(linked.title, linked.authorName)))
            PublisherBook(
              title: linked.title,
              year: linked.year,
              author: linked.authorName,
              imagePath: linked.imageUrl == null
                  ? null
                  : api.absoluteUrl(linked.imageUrl!),
              detail: linked.toDetail(),
            ),
      ];
      final writerNames = <String>[];
      final seenNames = <String>{};
      for (final name in [
        ...books.map((book) => book.author),
        ...linkedWriters.map((writer) => writer.name),
        ..._profile.writersWorkedWith,
      ]) {
        final trimmed = name.trim();
        if (trimmed.isNotEmpty && seenNames.add(trimmed.toLowerCase())) {
          writerNames.add(trimmed);
        }
      }

      final writersByName = <String, WriterProfile>{};
      try {
        final writerResult = await api.get('/api/profiles?role=Writer');
        if (writerResult is! List) {
          throw const ContentApiException(
            'The backend returned an invalid writer list.',
          );
        }
        for (final json in writerResult.whereType<Map<String, dynamic>>()) {
          final writer = WriterProfile.fromJson(json);
          if (writer.name.trim().isNotEmpty) {
            writersByName[writer.name.trim().toLowerCase()] = writer;
          }
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not load writer profiles: $error')),
          );
        }
      }
      for (final linked in linkedWriters) {
        writersByName[linked.name.trim().toLowerCase()] = WriterProfile(
          name: linked.name,
          accountId: linked.uid,
          profileImagePath: linked.imageUrl,
        );
      }
      final writerProfiles = writerNames
          .map(
            (name) =>
                writersByName[name.toLowerCase()] ?? WriterProfile(name: name),
          )
          .toList();
      if (!mounted) return;
      setState(() {
        _profile = _profile.withPublicationData(
          writersWorkedWith: writerNames,
          writerProfiles: writerProfiles,
          books: books,
        );
        if (widget.isCurrentUser) {
          PublisherProfileScreen.currentUser = _profile;
        }
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load publisher books: $error')),
      );
    }
  }

  Future<void> _editProfile() async {
    final result = await showDialog<PublisherProfile>(
      context: context,
      builder: (_) => _PublisherProfileEditDialog(profile: _profile),
    );
    if (result == null || !mounted) return;
    if (widget.isCurrentUser) {
      final api = ContentApi();
      try {
        await api.put('/api/publisher/profile', {
          'name': result.name,
          'description': result.description,
          'genresPublished': result.genresPublished,
          'bookFairParticipation': result.bookFairParticipation,
          'publishingModel': result.publishingModel,
          'printOnDemand': result.printOnDemand,
          'manuscriptSubmissionGuidelines':
              result.manuscriptSubmissionGuidelines,
          'manuscriptFeedbackTime': result.manuscriptFeedbackTime,
          'averageBookPublishingTime': result.averageBookPublishingTime,
          'inHouseEditorialTeam': result.inHouseEditorialTeam,
          'isbnSupport': result.isbnSupport,
          'authorRoyaltyTerms': result.authorRoyaltyTerms,
          'royaltyModel': result.royaltyModel,
          'salesReportsForAuthors': result.salesReportsForAuthors,
          'complimentaryCopies': result.complimentaryCopies,
          'contractDuration': result.contractDuration,
          ...await api.imagePayload('publisherImageBase64', result.imagePath),
        });
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save your profile: $error')),
        );
        return;
      }
    }
    setState(() => _profile = result);
    if (widget.isCurrentUser) PublisherProfileScreen.currentUser = result;
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showLogoutConfirmationDialog(context);
    if (shouldLogout != true || !mounted) return;

    await AuthService().signOut();
    WriterProfileScreen.currentUser = const WriterProfile(name: 'Your profile');
    WriterProfileScreen.currentAvatarPath = null;
    PublisherProfileScreen.currentUser = null;
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => ProfileSettingsSheet(
        onEditProfile: () {
          Navigator.pop(sheetContext);
          _editProfile();
        },
        onLogout: () {
          Navigator.pop(sheetContext);
          _confirmLogout();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editable = widget.isCurrentUser;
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
                final horizontalPadding = (constraints.maxWidth * .045).clamp(
                  14.0,
                  26.0,
                );
                final bottomNavHorizontalPadding =
                    (constraints.maxWidth * 0.05).clamp(
                      mobile ? 16.0 : 20.0,
                      38.0,
                    );
                return Column(
                  children: [
                    NovellyTopBar(
                      theme: theme,
                      title: 'Publisher Profile',
                      titleFontSize: 21,
                      showBack: !editable,
                      horizontalPadding: horizontalPadding,
                      topPadding: 6,
                      bottomPadding: 10,
                      trailing: [
                        if (editable)
                          ProfileSettingsButton(
                            theme: theme,
                            onPressed: _openSettingsSheet,
                          ),
                      ],
                    ),
                    Expanded(
                      child: SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            Expanded(
                              child: RefreshIndicator(
                                color: theme.accentGold,
                                backgroundColor: theme.cardColor,
                                onRefresh: () => _profile.accountId.isNotEmpty
                                    ? _loadPublisherBooks()
                                    : Future<void>.value(),
                                child: ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: EdgeInsets.fromLTRB(
                                    horizontalPadding,
                                    12,
                                    horizontalPadding,
                                    30,
                                  ),
                                  children: [
                                  Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 900,
                                ),
                                child: _profileHeader(mobile, editable, theme),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 900,
                                ),
                                child: _descriptionSection(theme),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 900,
                                ),
                                child: _writersSection(theme),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 900,
                                ),
                                child: _booksSection(theme),
                              ),
                            ),
                            if (_profile.accountId.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 900,
                                  ),
                                  child: _profileSection(
                                    theme: theme,
                                    child: ReviewsSection(
                                      target: ReviewTarget.publisher,
                                      targetId: _profile.accountId,
                                      title: 'Reviews',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                      if (editable)
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            bottomNavHorizontalPadding,
                            mobile ? 7 : 10,
                            bottomNavHorizontalPadding,
                            mobile ? 8 : 10,
                          ),
                          child: NovellyBottomNavigation(
                            libraryLabel: 'My Publishing',
                            libraryIcon: Icons.menu_book_outlined,
                            selectedDestination:
                                NovellyNavigationDestination.profile,
                            compact: mobile,
                            onDestinationSelected: (destination) {
                              handleNovellyNavigation(
                                context: context,
                                currentDestination:
                                    NovellyNavigationDestination.profile,
                                targetDestination: destination,
                              );
                            },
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

  BoxDecoration _cardDecoration(NovellyThemeData theme) => BoxDecoration(
    color: theme.isDark ? const Color(0xFF11262B) : const Color(0xFFFAFBFB),
    borderRadius: BorderRadius.circular(18),
    border: Border.all(
      color: theme.isDark
          ? _boiMelaGreen.withValues(alpha: 0.5)
          : _boiMelaGreen.withValues(alpha: 0.2),
      width: 1.1,
    ),
    boxShadow: [
      BoxShadow(
        color: theme.isDark
            ? Colors.black.withValues(alpha: 0.25)
            : _boiMelaGreen.withValues(alpha: 0.04),
        blurRadius: 12,
        offset: const Offset(0, 3),
      ),
    ],
  );

  Widget _profileHeader(
    bool mobile,
    bool editable,
    NovellyThemeData theme,
  ) {
    final avatarRadius = mobile ? 52.0 : 58.0;
    final hasImage =
        _profile.imagePath != null && _profile.imagePath!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(theme),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _boiMelaGreen,
                        boxShadow: [
                          BoxShadow(
                            color: _boiMelaGreen.withValues(
                              alpha: theme.isDark ? 0.38 : 0.24,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: avatarRadius,
                        backgroundColor: theme.isDark
                            ? const Color(0xFF11262B)
                            : const Color(0xFFF0F5F6),
                        backgroundImage: hasImage
                            ? imageProviderForPath(_profile.imagePath!)
                            : null,
                        child: hasImage
                            ? null
                            : Icon(
                                Icons.apartment_rounded,
                                color: theme.isDark
                                    ? theme.accentGold
                                    : _boiMelaGreen,
                                size: avatarRadius,
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _profile.name.trim().isEmpty
                          ? 'Publisher'
                          : _profile.name,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.isDark ? Colors.white : _deepTealInk,
                        fontFamily: 'Georgia',
                        fontSize: mobile ? 20 : 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_profile.publishedBookCount} books published',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.mutedColor, fontSize: 12.5),
                    ),
                  ],
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.isDark
                          ? _boiMelaGreen.withValues(alpha: 0.35)
                          : const Color(0xFFE8F1F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.isDark
                            ? _boiMelaGreen.withValues(alpha: 0.6)
                            : _boiMelaGreen.withValues(alpha: 0.3),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      'Publisher',
                      style: TextStyle(
                        color: theme.isDark ? Colors.white : _deepTealInk,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: theme.isDark
                  ? const Color(0xFF15333B)
                  : const Color(0xFFE8F1F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.isDark
                    ? _boiMelaGreen.withValues(alpha: 0.5)
                    : _boiMelaGreen.withValues(alpha: 0.25),
                width: 0.8,
              ),
            ),
            child: Row(
              children: [
                _publisherStat(
                  'Published books',
                  '${_profile.publishedBookCount}',
                  Icons.menu_book_outlined,
                  theme,
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: theme.isDark
                      ? _boiMelaGreen.withValues(alpha: 0.4)
                      : _boiMelaGreen.withValues(alpha: 0.25),
                ),
                _publisherStat(
                  'Writers',
                  '${_displayWriters.length}',
                  Icons.edit_note_rounded,
                  theme,
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: theme.isDark
                      ? _boiMelaGreen.withValues(alpha: 0.4)
                      : _boiMelaGreen.withValues(alpha: 0.25),
                ),
                _publisherStat(
                  'Titles',
                  '${_profile.books.length}',
                  Icons.auto_stories_outlined,
                  theme,
                ),
              ],
            ),
          ),
          if (_profile.accountId.isNotEmpty) ...[
            const SizedBox(height: 6),
            FollowBar(uid: _profile.accountId, showButton: !editable),
          ],
          if (!editable) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => openDirectChat(
                  context,
                  userId: _profile.accountId,
                  userName: _profile.name,
                  avatarPath: _profile.imagePath,
                ),
                icon: const Icon(Icons.chat_bubble_outline, size: 18),
                label: const Text('Message'),
                style: FilledButton.styleFrom(
                  backgroundColor: _boiMelaGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 19,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
          if (editable) ...[
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CommissionsScreen(asClient: true),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: theme.isDark
                      ? const Color(0xFF15333B)
                      : const Color(0xFFE8F1F2),
                  foregroundColor: theme.isDark ? Colors.white : _deepTealInk,
                  side: BorderSide(
                    color: theme.isDark
                        ? theme.accentGold.withValues(alpha: 0.45)
                        : _boiMelaGreen.withValues(alpha: 0.28),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  Icons.palette_outlined,
                  size: 16,
                  color: theme.isDark ? theme.accentGold : _boiMelaGreen,
                ),
                label: const Text('My cover art requests'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _publisherStat(
    String label,
    String value,
    IconData icon,
    NovellyThemeData theme,
  ) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: theme.isDark ? theme.accentGold : _boiMelaGreen,
            ),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                color: theme.isDark ? Colors.white : _deepTealInk,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: theme.mutedColor,
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );

  Widget _descriptionSection(NovellyThemeData theme) {
    final description = _profile.description.trim();
    final genres = _profile.genresPublished.trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: _cardDecoration(theme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 19,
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
              const SizedBox(width: 8),
              Text(
                'Description',
                style: TextStyle(
                  color: theme.isDark ? Colors.white : _deepTealInk,
                  fontFamily: 'Georgia',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description.isEmpty ? 'Not specified' : description,
            style: TextStyle(
              color: theme.mutedColor,
              height: 1.5,
              fontSize: 14,
            ),
          ),
          if (genres.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: theme.lineColor),
            ),
            Text(
              'Publishes: $genres',
              style: TextStyle(
                color: theme.mutedColor,
                height: 1.45,
                fontSize: 13.5,
              ),
            ),
          ],
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 7),
                        child: Divider(height: 1, color: Color(0xFFF0EADF)),
                      ),
                      _detailRow('Genres Published', _profile.genresPublished),
                      _detailRow(
                        'Book Fair Participation',
                        _profile.bookFairParticipation,
                      ),
                      _detailRow('Publishing Model', _profile.publishingModel),
                      _detailRow('Print-on-Demand', _profile.printOnDemand),
                      _detailRow(
                        'Manuscript Submission Guidelines',
                        _profile.manuscriptSubmissionGuidelines,
                      ),
                      _detailRow(
                        'Manuscript Feedback Time',
                        _profile.manuscriptFeedbackTime,
                      ),
                      _detailRow(
                        'Average Book Publishing Time',
                        _profile.averageBookPublishingTime,
                      ),
                      _detailRow(
                        'In-house Editorial Team',
                        _profile.inHouseEditorialTeam,
                      ),
                      _detailRow('ISBN Support', _profile.isbnSupport),
                      _detailRow(
                        'Author Royalty Percentage or Terms',
                        _profile.authorRoyaltyTerms,
                      ),
                      _detailRow('Royalty Model', _profile.royaltyModel),
                      _detailRow(
                        'Sales Reports for Authors',
                        _profile.salesReportsForAuthors,
                      ),
                      _detailRow(
                        'Complimentary Copies',
                        _profile.complimentaryCopies,
                      ),
                      _detailRow(
                        'Contract Duration',
                        _profile.contractDuration,
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                foregroundColor: _gold,
                padding: const EdgeInsets.symmetric(vertical: 10),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                _expanded ? 'See less ↑' : 'See more →',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: _ink,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value.trim().isEmpty ? 'Not specified' : value,
              style: const TextStyle(color: _muted, height: 1.45, fontSize: 14),
            ),
          ],
        ),
      ),
      const Divider(height: 1, color: Color(0xFFF0EADF)),
    ],
  );

  Widget _profileSection({
    required Widget child,
    NovellyThemeData? theme,
  }) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _cardDecoration(theme ?? NovellyThemeData.paperCream),
    child: child,
  );

  Widget _writersSection(NovellyThemeData theme) {
    final writers = _displayWriters;
    return _profileSection(
      theme: theme,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: theme.isDark
                  ? const Color(0xFF132E35)
                  : const Color(0xFFF0F5F6),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.edit_note_rounded,
              color: theme.isDark ? theme.accentGold : _boiMelaGreen,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 18,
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
                    const SizedBox(width: 8),
                    Text(
                      'Writer worked with',
                      style: TextStyle(
                        color: theme.isDark ? Colors.white : _deepTealInk,
                        fontFamily: 'Georgia',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (writers.isEmpty)
                  Text(
                    'No published author credits yet.',
                    style: TextStyle(color: theme.mutedColor, fontSize: 12),
                  )
                else
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: writers
                        .take(5)
                        .map((w) => _writerChip(w, theme))
                        .toList(),
                  ),
              ],
            ),
          ),
          if (writers.length > 5)
            TextButton(
              onPressed: () => _showAllWriters(context),
              style: TextButton.styleFrom(foregroundColor: theme.accentGold),
              child: const Text('See more  ›'),
            ),
        ],
      ),
    );
  }

  Widget _writerChip(WriterProfile writer, NovellyThemeData theme) => SizedBox(
    width: 54,
    child: InkWell(
      onTap: writer.accountId.isEmpty
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => WriterProfileScreen(profile: writer),
              ),
            ),
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: theme.isDark
                ? const Color(0xFF15333B)
                : const Color(0xFFE8F1F2),
            backgroundImage: writer.profileImagePath == null
                ? null
                : imageProviderForPath(writer.profileImagePath!),
            child: writer.profileImagePath == null
                ? Text(
                    _initials(writer.name),
                    style: TextStyle(
                      color: theme.isDark ? Colors.white : _deepTealInk,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 26,
            child: Text(
              writer.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.isDark ? Colors.white : _deepTealInk,
                fontSize: 9,
                height: 1.1,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _booksSection(NovellyThemeData theme) => _profileSection(
    theme: theme,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 19,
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
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Books',
                style: TextStyle(
                  color: theme.isDark ? Colors.white : _deepTealInk,
                  fontFamily: 'Georgia',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${_profile.books.length} titles',
              style: TextStyle(color: theme.mutedColor, fontSize: 12.5),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_profile.books.isEmpty)
          Text(
            'No books listed yet.',
            style: TextStyle(color: theme.mutedColor, fontSize: 13.5),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final gridWidth = constraints.maxWidth;
              final mobile = gridWidth < 600;
              final columns = bookGridColumnsForWidth(gridWidth);
              final spacing = mobile ? 12.0 : 16.0;
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final aspectRatio = bookGridChildAspectRatio(
                gridWidth: gridWidth,
                columns: columns,
                crossAxisSpacing: spacing,
                textScaleFactor: textScale,
              );
              return GridView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _profile.books.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: mobile ? 14 : 18,
                  childAspectRatio: aspectRatio,
                ),
                itemBuilder: (context, index) {
                  final book = _profile.books[index];
                  final detail = book.detail;
                  return BookStoreCard(
                    title: book.title,
                    author: book.author.trim().isNotEmpty
                        ? book.author
                        : book.year,
                    imagePath: book.imagePath,
                    theme: theme,
                    compact: mobile,
                    onTap: detail == null
                        ? () {}
                        : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => BookDetailScreen(book: detail),
                            ),
                          ),
                  );
                },
              );
            },
          ),
      ],
    ),
  );

  String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length > 1) return '${words.first[0]}${words.last[0]}';
    return words.first.isEmpty ? '?' : words.first[0];
  }

  Future<void> _showAllWriters(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: _paper,
      title: const Text('Writers worked with'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _displayWriters
            .map(
              (writer) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE8D8C1),
                  backgroundImage: writer.profileImagePath == null
                      ? null
                      : imageProviderForPath(writer.profileImagePath!),
                  child: writer.profileImagePath == null
                      ? Text(_initials(writer.name))
                      : null,
                ),
                title: Text(writer.name, style: const TextStyle(color: _ink)),
                onTap: writer.accountId.isEmpty
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => WriterProfileScreen(profile: writer),
                        ),
                      ),
              ),
            )
            .toList(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class _PublisherProfileEditDialog extends StatefulWidget {
  const _PublisherProfileEditDialog({required this.profile});

  final PublisherProfile profile;

  @override
  State<_PublisherProfileEditDialog> createState() =>
      _PublisherProfileEditDialogState();
}

class _PublisherProfileEditDialogState
    extends State<_PublisherProfileEditDialog> {
  late final _name = TextEditingController(text: widget.profile.name);
  late final _description = TextEditingController(
    text: widget.profile.description,
  );
  late final _genres = TextEditingController(
    text: widget.profile.genresPublished,
  );
  late final _guidelines = TextEditingController(
    text: widget.profile.manuscriptSubmissionGuidelines,
  );
  late final _feedbackTime = TextEditingController(
    text: widget.profile.manuscriptFeedbackTime,
  );
  late final _publishingTime = TextEditingController(
    text: widget.profile.averageBookPublishingTime,
  );
  late final _royaltyTerms = TextEditingController(
    text: widget.profile.authorRoyaltyTerms,
  );
  late final _contractDuration = TextEditingController(
    text: widget.profile.contractDuration,
  );
  late String _bookFairParticipation = widget.profile.bookFairParticipation;
  late String _publishingModel = widget.profile.publishingModel;
  late String _printOnDemand = widget.profile.printOnDemand;
  late String _editorialTeam = widget.profile.inHouseEditorialTeam;
  late String _isbnSupport = widget.profile.isbnSupport;
  late String _royaltyModel = widget.profile.royaltyModel;
  late String _salesReports = widget.profile.salesReportsForAuthors;
  late String _complimentaryCopies = widget.profile.complimentaryCopies;
  String? _imagePath;

  @override
  void initState() {
    super.initState();
    _imagePath = widget.profile.imagePath;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _genres.dispose();
    _guidelines.dispose();
    _feedbackTime.dispose();
    _publishingTime.dispose();
    _royaltyTerms.dispose();
    _contractDuration.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (image != null && mounted) setState(() => _imagePath = image.path);
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: _paper,
    insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 540,
        maxHeight: MediaQuery.sizeOf(context).height * .88,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(22, 16, 12, 16),
            decoration: const BoxDecoration(
              color: _ink,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Edit Profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF5EC),
                          border: Border.all(color: const Color(0xFFE2CEB3)),
                          shape: BoxShape.circle,
                          image: _imagePath == null
                              ? null
                              : DecorationImage(
                                  image: imageProviderForPath(_imagePath!),
                                  fit: BoxFit.cover,
                                ),
                        ),
                        child: _imagePath == null
                            ? const Icon(Icons.apartment_outlined, color: _gold)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Publisher image',
                          style: const TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Change'),
                        style: TextButton.styleFrom(foregroundColor: _ink),
                      ),
                    ],
                  ),
                  const SizedBox(height: 17),
                  _textField('Publisher name', _name),
                  const SizedBox(height: 13),
                  _textField(
                    'Description',
                    _description,
                    maxLines: 4,
                    helperText:
                        'Introduce your publishing house and the books you publish.',
                  ),
                  const SizedBox(height: 13),
                  _textField('Genres Published', _genres),
                  const SizedBox(height: 13),
                  _choiceField(
                    'Book Fair Participation',
                    _bookFairParticipation,
                    const ['Yes', 'No'],
                    (value) => _bookFairParticipation = value,
                  ),
                  const SizedBox(height: 13),
                  _choiceField(
                    'Publishing Model',
                    _publishingModel,
                    const ['Self-publishing', 'Traditional', 'Hybrid'],
                    (value) => _publishingModel = value,
                  ),
                  const SizedBox(height: 13),
                  _choiceField(
                    'Print-on-Demand',
                    _printOnDemand,
                    const ['Yes', 'No'],
                    (value) => _printOnDemand = value,
                  ),
                  const SizedBox(height: 13),
                  _textField(
                    'Manuscript Submission Guidelines',
                    _guidelines,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 13),
                  _textField('Manuscript Feedback Time', _feedbackTime),
                  const SizedBox(height: 13),
                  _textField('Average Book Publishing Time', _publishingTime),
                  const SizedBox(height: 13),
                  _choiceField(
                    'In-house Editorial Team',
                    _editorialTeam,
                    const ['Yes', 'No'],
                    (value) => _editorialTeam = value,
                  ),
                  const SizedBox(height: 13),
                  _choiceField('ISBN Support', _isbnSupport, const [
                    'Yes',
                    'No',
                  ], (value) => _isbnSupport = value),
                  const SizedBox(height: 13),
                  _textField(
                    'Author Royalty Percentage or Terms',
                    _royaltyTerms,
                    helperText: 'For example, a percentage or contract terms.',
                  ),
                  const SizedBox(height: 13),
                  _choiceField('Royalty Model', _royaltyModel, const [
                    'Prepaid',
                    'Postpaid',
                    'Both',
                  ], (value) => _royaltyModel = value),
                  const SizedBox(height: 13),
                  _choiceField(
                    'Sales Reports for Authors',
                    _salesReports,
                    const ['Yes', 'No'],
                    (value) => _salesReports = value,
                  ),
                  const SizedBox(height: 13),
                  _choiceField(
                    'Complimentary Copies',
                    _complimentaryCopies,
                    const ['Yes', 'No'],
                    (value) => _complimentaryCopies = value,
                  ),
                  const SizedBox(height: 13),
                  _textField('Contract Duration', _contractDuration),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _ink,
                      side: const BorderSide(color: _line),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                      context,
                      PublisherProfile(
                        name: _name.text.trim().isEmpty
                            ? widget.profile.name
                            : _name.text.trim(),
                        accountId: widget.profile.accountId,
                        publishedBookCount: widget.profile.publishedBookCount,
                        imagePath: _imagePath,
                        writersWorkedWith: widget.profile.writersWorkedWith,
                        writerProfiles: widget.profile.writerProfiles,
                        books: widget.profile.books,
                        description: _description.text.trim(),
                        genresPublished: _genres.text.trim(),
                        bookFairParticipation: _bookFairParticipation,
                        publishingModel: _publishingModel,
                        printOnDemand: _printOnDemand,
                        manuscriptSubmissionGuidelines: _guidelines.text.trim(),
                        manuscriptFeedbackTime: _feedbackTime.text.trim(),
                        averageBookPublishingTime: _publishingTime.text.trim(),
                        inHouseEditorialTeam: _editorialTeam,
                        isbnSupport: _isbnSupport,
                        authorRoyaltyTerms: _royaltyTerms.text.trim(),
                        royaltyModel: _royaltyModel,
                        salesReportsForAuthors: _salesReports,
                        complimentaryCopies: _complimentaryCopies,
                        contractDuration: _contractDuration.text.trim(),
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Save changes'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _textField(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    String? helperText,
  }) => TextField(
    controller: controller,
    maxLines: maxLines,
    minLines: maxLines == 1 ? 1 : 3,
    textCapitalization: TextCapitalization.sentences,
    decoration: _inputDecoration(label, helperText: helperText),
  );

  Widget _choiceField(
    String label,
    String value,
    List<String> choices,
    ValueChanged<String> onChanged,
  ) {
    final options = [
      '',
      if (value.isNotEmpty && !choices.contains(value)) value,
      ...choices,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 5),
          child: Text(
            label,
            style: const TextStyle(
              color: _ink,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: _inputDecoration(label, showHint: false),
          items: options
              .map(
                (option) => DropdownMenuItem(
                  value: option,
                  child: Text(option.isEmpty ? 'Not specified' : option),
                ),
              )
              .toList(),
          onChanged: (selection) {
            if (selection != null) setState(() => onChanged(selection));
          },
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(
    String label, {
    String? helperText,
    bool showHint = true,
  }) => InputDecoration(
    hintText: showHint ? label : null,
    helperText: helperText,
    filled: true,
    fillColor: const Color(0xFFFFFCF6),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _ink, width: 1.4),
    ),
  );
}
