import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../logout_confirmation.dart';
import '../Splash,login,register/login.dart';
import '../auth/auth_service.dart';
import '../chat/direct_chat.dart';
import '../main_page/book_detail.dart';
import '../main_page/discover_book.dart';
import '../main_page/novelly_bottom_navigation.dart';
import '../main_page/writer_profile.dart';
import '../services/content_api.dart';
import '../services/social_api.dart';
import '../social/linked_profile.dart';
import '../social/open_profile.dart';
import '../social/social_widgets.dart';
import '../publisher/publisher._directory.dart';
import '../publisher/publisher_profile.dart';
import '../theme/theme_controller.dart';
import 'commissions_screen.dart';
import 'cover_commission_modal.dart';
import 'cover_design.dart';
import 'my_designs.dart';
import '../widgets/book_store_card.dart';
import '../widgets/image_provider_for_path.dart';
import '../widgets/novelly_top_bar.dart';

const _boiMelaGreen = Color(0xFF1A454F);
const _deepTealInk = Color(0xFF12343B);
const _ink = Color(0xFF173B43);
const _gold = Color(0xFFC89543);
const _muted = Color(0xFF6E787A);
const _line = Color(0x1F173B43);
const _card = Color(0xFFFFFFFF);

class CoverArtistProfileScreen extends StatefulWidget {
  const CoverArtistProfileScreen({
    this.profile,
    this.covers = const [],
    this.drafts = const [],
    this.books = const [],
    this.publishers = const [],
    this.coverArtists = const [],
    this.isCurrentUser = false,
    super.key,
  });

  final WriterProfile? profile;
  final List<CoverDesign> covers;
  final List<CoverDesign> drafts;
  final List<DiscoverBook> books;
  final List<PublisherEntry> publishers;
  final List<WriterProfile> coverArtists;
  final bool isCurrentUser;

  @override
  State<CoverArtistProfileScreen> createState() =>
      _CoverArtistProfileScreenState();
}

class _CoverArtistProfileScreenState extends State<CoverArtistProfileScreen> {
  String? _avatarPath;
  late final CoverArtistWorkspace _workspace;
  bool _descriptionExpanded = false;
  List<CoverDesign> _loadedPublicCovers = const [];
  WriterProfile? _loadedPublicProfile;
  List<LinkedProfile> _workedWith = const [];
  List<LinkedBook> _linkedBooks = const [];

  bool get _isOwnProfile =>
      widget.isCurrentUser &&
      WriterProfileScreen.currentUser.isCoverArtist &&
      (widget.profile == null ||
          (widget.profile!.accountId.isNotEmpty
              ? widget.profile!.accountId ==
                    WriterProfileScreen.currentUser.accountId
              : widget.profile!.name == WriterProfileScreen.currentUser.name));

  WriterProfile get _profile => _isOwnProfile
      ? WriterProfileScreen.currentUser
      : _loadedPublicProfile ??
            widget.profile ??
            const WriterProfile(name: 'Cover Artist');

  List<CoverDesign> get _covers => _isOwnProfile
      ? _workspace.covers
      : (_loadedPublicCovers.isNotEmpty ? _loadedPublicCovers : widget.covers);

  @override
  void initState() {
    super.initState();
    _workspace = CoverArtistWorkspace.forAccount(
      WriterProfileScreen.currentUser.accountId,
      initialCovers: widget.covers,
      initialDrafts: widget.drafts,
    );
    _avatarPath = _isOwnProfile
        ? WriterProfileScreen.currentAvatarPath ??
              WriterProfileScreen.currentUser.profileImagePath
        : widget.profile?.profileImagePath;
    final workedWithUid = _isOwnProfile
        ? WriterProfileScreen.currentUser.accountId
        : widget.profile?.accountId ?? '';
    if (workedWithUid.isNotEmpty) _loadWorkedWith(workedWithUid);
    if (_isOwnProfile) {
      _loadOwnProfile();
      _loadOwnCovers();
    } else if (widget.profile?.accountId.isNotEmpty ?? false) {
      _loadPublicProfile(widget.profile!.accountId);
      _loadPublicCovers(widget.profile!.accountId);
    }
  }

  Future<void> _refreshProfile() async {
    final workedWithUid = _isOwnProfile
        ? WriterProfileScreen.currentUser.accountId
        : widget.profile?.accountId ?? '';
    await Future.wait<void>([
      if (workedWithUid.isNotEmpty) _loadWorkedWith(workedWithUid),
      if (_isOwnProfile) ...[
        _loadOwnProfile(),
        _loadOwnCovers(),
      ] else if (widget.profile?.accountId.isNotEmpty ?? false) ...[
        _loadPublicProfile(widget.profile!.accountId),
        _loadPublicCovers(widget.profile!.accountId),
      ],
    ]);
  }

  /// Clients with a completed commission and authors whose published books
  /// credit this artist, both linked automatically by the backend.
  Future<void> _loadWorkedWith(String uid) async {
    try {
      final result = await ContentApi().get(
        '/api/profiles/${Uri.encodeComponent(uid)}',
      );
      if (result is! Map<String, dynamic> || !mounted) return;
      setState(() {
        _workedWith = parseLinkedProfiles(result['workedWith']);
        _linkedBooks = parseLinkedBooks(result['linkedBooks']);
      });
    } catch (_) {
      // The section just stays empty if this can't be loaded.
    }
  }

  Future<void> _loadPublicProfile(String accountId) async {
    try {
      final result = await ContentApi().get(
        '/api/profiles/${Uri.encodeComponent(accountId)}',
      );
      if (result is! Map<String, dynamic>) {
        throw const ContentApiException(
          'The backend returned an invalid artist profile.',
        );
      }
      final profile = WriterProfile.fromJson(result);
      if (!mounted) return;
      setState(() {
        _loadedPublicProfile = profile;
        _avatarPath = profile.profileImagePath;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not refresh this artist profile: $error'),
        ),
      );
    }
  }

  Future<void> _loadOwnProfile() async {
    final uid = WriterProfileScreen.currentUser.accountId;
    if (uid.isEmpty) return;
    try {
      final result = await ContentApi().get(
        '/api/profiles/${Uri.encodeComponent(uid)}',
      );
      if (result is! Map<String, dynamic>) {
        throw const ContentApiException(
          'The backend returned an invalid artist profile.',
        );
      }
      final profile = WriterProfile.fromJson(result);
      if (!mounted) return;
      setState(() {
        WriterProfileScreen.currentUser = profile;
        WriterProfileScreen.currentAvatarPath = profile.profileImagePath;
        _avatarPath = profile.profileImagePath;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh your profile: $error')),
      );
    }
  }

  Future<void> _loadOwnCovers() async {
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
        SnackBar(content: Text('Could not load your covers: $error')),
      );
    }
  }

  Future<void> _loadPublicCovers(String accountId) async {
    try {
      final result = await ContentApi().get(
        '/api/cover-designs?ownerUid=${Uri.encodeQueryComponent(accountId)}',
      );
      if (result is! List) {
        throw const ContentApiException(
          'The backend returned an invalid design list.',
        );
      }
      final api = ContentApi();
      final covers = result
          .whereType<Map<String, dynamic>>()
          .map((json) => _designFromJson(json, api: api))
          .toList();
      if (mounted) setState(() => _loadedPublicCovers = covers);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load this artist’s covers: $error')),
      );
    }
  }

  CoverDesign _designFromJson(Map<String, dynamic> json, {ContentApi? api}) {
    final image = json['imageBase64'];
    final color = json['color'];
    final contentApi = api ?? ContentApi();
    return CoverDesign(
      id: json['id'] is String ? json['id'] as String : '',
      title: json['title'] is String ? json['title'] as String : '',
      creator: json['creator'] is String ? json['creator'] as String : '',
      author: json['author'] is String ? json['author'] as String : '',
      year: json['year'] is String ? json['year'] as String : '',
      color: Color(color is int ? color : 0xFFC89543),
      imageBytes: image is String ? base64Decode(image) : null,
      imageUrl: contentApi.absoluteUrl(
        json['imageUrl'] is String ? json['imageUrl'] as String : null,
      ),
      isDraft: json['status'] != 'published',
      imageContentType: json['imageContentType'] is String
          ? json['imageContentType'] as String
          : 'image/jpeg',
    );
  }

  Future<void> _editProfile() async {
    final result = await showDialog<_CoverArtistEditResult>(
      context: context,
      builder: (_) => _CoverArtistProfileEditDialog(
        profile: _profile,
        avatarPath: _avatarPath,
      ),
    );
    if (result == null || !mounted) return;
    final api = ContentApi();
    try {
      final profile = result.profile;
      await api.put('/api/profile/public', {
        'name': profile.name,
        'about': profile.about,
        'goodreads': profile.goodreads,
        'facebook': profile.facebook,
        'instagram': profile.instagram,
        'website': profile.website,
        'publishers': profile.publishers,
        'designSpecialization': profile.designSpecialization,
        'artStyle': profile.artStyle,
        'servicesOffered': profile.servicesOffered,
        'yearsOfExperience': profile.yearsOfExperience,
        'designTools': profile.designTools,
        'workAvailability': profile.workAvailability,
        'acceptsCustomRequests': profile.acceptsCustomRequests,
        'pricingPackages': profile.pricingPackages,
        'averageDeliveryTime': profile.averageDeliveryTime,
        'revisionPolicy': profile.revisionPolicy,
        ...await api.imagePayload('profileImageBase64', result.avatarPath),
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save your profile: $error')),
      );
      return;
    }
    WriterProfileScreen.currentUser = result.profile;
    WriterProfileScreen.currentAvatarPath = result.avatarPath;
    setState(() => _avatarPath = result.avatarPath);
  }

  void _openDesigns() {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => MyDesignsScreen(
              covers: List.unmodifiable(_workspace.covers),
              drafts: List.unmodifiable(_workspace.drafts),
              showBack: true,
            ),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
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

  void _navigate(NovellyNavigationDestination destination) {
    handleNovellyNavigation(
      context: context,
      currentDestination: NovellyNavigationDestination.profile,
      targetDestination: destination,
      coverDesigns: List.unmodifiable(_covers),
      coverDrafts: List.unmodifiable(_workspace.drafts),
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
    final account = WriterProfileScreen.currentUser;
    final profile = _profile;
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
                      title: 'Cover Artist Profile',
                      titleFontSize: 21,
                      showBack: !_isOwnProfile,
                      horizontalPadding: horizontalPadding,
                      topPadding: 6,
                      bottomPadding: 10,
                      trailing: [
                        if (_isOwnProfile)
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
                                onRefresh: _refreshProfile,
                                child: ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: EdgeInsets.fromLTRB(
                                    horizontalPadding,
                                    12,
                                    horizontalPadding,
                                    20,
                                  ),
                                  children: [
                                  _profileHeroCard(profile, compact, theme),
                            const SizedBox(height: 14),
                            _descriptionCard(profile, compact, theme),
                            const SizedBox(height: 14),
                            _coversCard(compact, theme),
                            const SizedBox(height: 14),
                            _workedWithCard(compact, theme),
                            if (_linkedBooks.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              _linkedBooksCard(compact, theme),
                            ],
                            if (profile.accountId.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: _cardDecoration(theme),
                                child: ReviewsSection(
                                  target: ReviewTarget.coverArtist,
                                  targetId: profile.accountId,
                                  title: 'Reviews',
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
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
                          libraryLabel: account.isCoverArtist
                              ? 'My Designs'
                              : account.isPublisher
                              ? 'My Publishing'
                              : 'My Book',
                          libraryIcon: account.isCoverArtist
                              ? Icons.palette_outlined
                              : Icons.menu_book_outlined,
                          selectedDestination:
                              NovellyNavigationDestination.profile,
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

  Widget _profileHeroCard(
    WriterProfile profile,
    bool compact,
    NovellyThemeData theme,
  ) => Container(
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
                      radius: compact ? 52 : 58,
                      backgroundColor: theme.isDark
                          ? const Color(0xFF11262B)
                          : const Color(0xFFF0F5F6),
                      backgroundImage: _avatarPath == null
                          ? null
                          : imageProviderForPath(_avatarPath!),
                      child: _avatarPath == null
                          ? Icon(
                              Icons.person,
                              color: theme.isDark
                                  ? theme.accentGold
                                  : _boiMelaGreen,
                              size: compact ? 52 : 58,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    profile.name,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.isDark ? Colors.white : _deepTealInk,
                      fontFamily: 'Georgia',
                      fontSize: compact ? 20 : 23,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Artist of ${_covers.length} covers',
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
                    'Cover Artist',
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
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: theme.isDark
                ? const Color(0xFF132E35)
                : const Color(0xFFF0F5F6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.isDark
                  ? _boiMelaGreen.withValues(alpha: 0.35)
                  : _boiMelaGreen.withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            children: [
              _statItem(
                '${_covers.length}',
                'Covers',
                Icons.palette_outlined,
                theme,
              ),
              Container(
                width: 1,
                height: 24,
                color: theme.isDark
                    ? _boiMelaGreen.withValues(alpha: 0.4)
                    : _boiMelaGreen.withValues(alpha: 0.15),
              ),
              _statItem(
                '${_profile.publishers.length}',
                'Publishers',
                Icons.apartment_rounded,
                theme,
              ),
              Container(
                width: 1,
                height: 24,
                color: theme.isDark
                    ? _boiMelaGreen.withValues(alpha: 0.4)
                    : _boiMelaGreen.withValues(alpha: 0.15),
              ),
              _statItem(
                '—',
                'Years on Novelly',
                Icons.schedule_rounded,
                theme,
              ),
            ],
          ),
        ),
        if (profile.accountId.isNotEmpty) ...[
          const SizedBox(height: 12),
          FollowBar(
            uid: profile.accountId,
            initialFollowing: _isOwnProfile ? null : profile.isFollowing,
            initialFollowers: _isOwnProfile ? null : profile.followers,
            initialFollowingCount: _isOwnProfile ? null : profile.following,
          ),
        ],
        const SizedBox(height: 12),
        _actions(compact, theme),
      ],
    ),
  );

  Widget _statItem(
    String value,
    String label,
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

  Widget _descriptionCard(
    WriterProfile profile,
    bool compact,
    NovellyThemeData theme,
  ) {
    final description = profile.about.trim().isEmpty
        ? _isOwnProfile
              ? 'Add a short introduction about yourself and your creative approach.'
              : 'No artist introduction provided.'
        : profile.about;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(theme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.history_edu_rounded,
                color: theme.isDark ? theme.accentGold : _boiMelaGreen,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                'About the Artist',
                style: TextStyle(
                  color: theme.isDark ? Colors.white : _deepTealInk,
                  fontFamily: 'Georgia',
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description,
                  maxLines: _descriptionExpanded ? null : 3,
                  overflow: _descriptionExpanded
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                  style: TextStyle(
                    color: profile.about.trim().isEmpty
                        ? theme.mutedColor
                        : (theme.isDark
                              ? const Color(0xFFD2E3E8)
                              : _deepTealInk),
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
                if (_descriptionExpanded) ...[
                  const SizedBox(height: 14),
                  _artistDetails(profile, compact),
                ],
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () =>
                  setState(() => _descriptionExpanded = !_descriptionExpanded),
              icon: Icon(
                _descriptionExpanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 18,
                color: theme.isDark ? theme.accentGold : _boiMelaGreen,
              ),
              label: Text(
                _descriptionExpanded ? 'See less' : 'See more',
                style: TextStyle(
                  color: theme.isDark ? Colors.white : _deepTealInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            ),
          ),
        ],
      ),
    );
  }

  Widget _coversCard(bool compact, NovellyThemeData theme) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _cardDecoration(theme),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(_isOwnProfile ? 'My Covers' : 'Covers', compact),
        const SizedBox(height: 10),
        _coverGallery(_covers, compact, theme),
      ],
    ),
  );

  Widget _workedWithCard(bool compact, NovellyThemeData theme) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _cardDecoration(theme),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Worked With', compact),
        const SizedBox(height: 10),
        _workedWithGallery(compact),
      ],
    ),
  );

  Widget _linkedBooksCard(bool compact, NovellyThemeData theme) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _cardDecoration(theme),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Covers on published books', compact),
        const SizedBox(height: 10),
        _linkedBooksList(),
      ],
    ),
  );

  Widget _artistDetails(WriterProfile profile, bool compact) {
    const details = [
      'Design Specialization',
      'Art Style',
      'Services Offered',
      'Years of Experience',
      'Design Tools',
      'Work Availability',
      'Custom Design Requests',
      'Pricing & Packages',
      'Average Delivery Time',
      'Revision Policy',
    ];
    final values = <String>[
      profile.designSpecialization,
      profile.artStyle,
      profile.servicesOffered,
      profile.yearsOfExperience,
      profile.designTools,
      profile.workAvailability,
      profile.acceptsCustomRequests,
      profile.pricingPackages,
      profile.averageDeliveryTime,
      profile.revisionPolicy,
    ];
    final hasDetails = values.any((value) => value.trim().isNotEmpty);
    if (!hasDetails && !_isOwnProfile) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: _card.withValues(alpha: .7),
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 13 : 17,
        vertical: compact ? 10 : 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < details.length; index++) ...[
            if (index > 0) const Divider(height: 15, color: _line),
            _artistDetailRow(
              details[index],
              values[index].trim().isEmpty
                  ? _isOwnProfile
                        ? 'Add this information to your profile.'
                        : 'Not specified'
                  : values[index],
              compact,
              muted: values[index].trim().isEmpty,
            ),
          ],
        ],
      ),
    );
  }

  Widget _artistDetailRow(
    String label,
    String value,
    bool compact, {
    required bool muted,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          color: _ink,
          fontSize: compact ? 12 : 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        value,
        style: TextStyle(
          color: muted ? _muted : _ink,
          fontSize: compact ? 12 : 14,
          height: 1.4,
        ),
      ),
    ],
  );

  Widget _actions(bool compact, NovellyThemeData theme) => _isOwnProfile
      ? Row(
          children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CommissionsScreen(),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      vertical: compact ? 11 : 13,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1F535E), _deepTealInk],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: theme.accentGold.withValues(alpha: 0.55),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _deepTealInk.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 17,
                          color: theme.accentGold,
                        ),
                        const SizedBox(width: 6),
                        const Flexible(
                          child: Text(
                            'Commissions',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _openDesigns,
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
                  padding: EdgeInsets.symmetric(
                    vertical: compact ? 11 : 13,
                    horizontal: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  Icons.palette_outlined,
                  size: 17,
                  color: theme.isDark ? theme.accentGold : _boiMelaGreen,
                ),
                label: const Text(
                  'My Designs',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        )
      : Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () => openDirectChat(
                  context,
                  userId: _profile.accountId,
                  userName: _profile.name,
                  avatarPath: _avatarPath,
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _boiMelaGreen,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: compact ? 11 : 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Message'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    builder: (_) => CoverCommissionModal(
                      artistName: _profile.name,
                      artistAccountId: _profile.accountId,
                    ),
                  );
                },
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
                  padding: EdgeInsets.symmetric(vertical: compact ? 11 : 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  Icons.palette_outlined,
                  size: 16,
                  color: theme.isDark ? theme.accentGold : _boiMelaGreen,
                ),
                label: const Text('Request Quote'),
              ),
            ),
          ],
        );

  Widget _sectionHeader(String title, bool compact) => Row(
    children: [
      Container(
        width: 4,
        height: compact ? 18 : 20,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_gold, _boiMelaGreen],
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: _ink,
            fontFamily: 'Georgia',
            fontSize: compact ? 16 : 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      TextButton(
        onPressed: _seeAllAction(title),
        style: TextButton.styleFrom(
          foregroundColor: _gold,
          padding: EdgeInsets.zero,
          minimumSize: const Size(40, 32),
        ),
        child: const Text('See all'),
      ),
    ],
  );

  VoidCallback? _seeAllAction(String title) {
    if (title == 'My Covers' && _isOwnProfile) return _openDesigns;
    if (title == 'Covers' && _covers.isNotEmpty) {
      return () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _ArtistCoversSeeAllScreen(
            artistName: _profile.name,
            covers: _covers,
          ),
        ),
      );
    }
    if (title == 'Worked With' && _workedWith.isNotEmpty) {
      return () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _ArtistClientsSeeAllScreen(
            artistName: _profile.name,
            clients: _workedWith,
          ),
        ),
      );
    }
    if (title == 'Covers on published books' && _linkedBooks.isNotEmpty) {
      return () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _ArtistLinkedBooksSeeAllScreen(
            artistName: _profile.name,
            books: _linkedBooks,
          ),
        ),
      );
    }
    return null;
  }

  Widget _emptySection(String message, IconData icon, bool compact) =>
      Container(
        height: compact ? 92 : 118,
        decoration: BoxDecoration(
          color: _card.withValues(alpha: .48),
          border: Border.all(color: _line.withValues(alpha: .7)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: const Color(0xFFC9BDA8), size: 22),
              const SizedBox(width: 9),
              Text(message, style: const TextStyle(color: _muted)),
            ],
          ),
        ),
      );

  Widget _coverGallery(
    List<CoverDesign> covers,
    bool compact,
    NovellyThemeData theme,
  ) {
    if (covers.isEmpty) {
      return _emptySection('No covers yet', Icons.palette_outlined, compact);
    }
    final cardWidth = compact ? 116.0 : 142.0;
    final listHeight = bookCardListHeight(
      cardWidth: cardWidth,
      textScaler: MediaQuery.textScalerOf(context),
      compact: compact,
    );
    return SizedBox(
      height: listHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: covers.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final cover = covers[index];
          final subtitle =
              '${cover.author}${cover.year.isEmpty ? '' : ' · ${cover.year}'}';
          return SizedBox(
            width: cardWidth,
            child: BookStoreCard(
              title: cover.title,
              author: subtitle,
              imagePath: cover.imageUrl,
              imageBytes: cover.imageBytes,
              theme: theme,
              compact: compact,
              onTap: () => showCoverViewer(context, cover),
            ),
          );
        },
      ),
    );
  }

  Widget _linkedBooksList() => Column(
    children: [
      for (final book in _linkedBooks)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: SizedBox(
            width: 38,
            height: 52,
            child: book.imageUrl == null
                ? const Icon(Icons.menu_book_outlined, color: _muted)
                : Image(
                    image: imageProviderForPath(book.imageUrl!),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.menu_book_outlined, color: _muted),
                  ),
          ),
          title: Text(book.title, style: const TextStyle(color: _ink)),
          subtitle: Text('by ${book.authorName}'),
          trailing: book.authorUid.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Open author',
                  icon: const Icon(Icons.person_outline, color: _muted),
                  onPressed: () => openProfileByUid(context, book.authorUid),
                ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BookDetailScreen(book: book.toDetail()),
            ),
          ),
        ),
    ],
  );

  /// Authors and publishers with a completed commission; tap to open them.
  Widget _workedWithGallery(bool compact) {
    if (_workedWith.isEmpty) {
      return _emptySection(
        _isOwnProfile
            ? 'Completed clients appear here'
            : 'No completed commissions yet',
        Icons.handshake_outlined,
        compact,
      );
    }
    return SizedBox(
      height: compact ? 96 : 118,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _workedWith.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final client = _workedWith[index];
          final image = client.imageUrl;
          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => openProfileByUid(context, client.uid),
            child: Container(
              width: compact ? 90 : 116,
              decoration: BoxDecoration(
                color: _card.withValues(alpha: .7),
                border: Border.all(color: _line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: compact ? 18 : 23,
                    backgroundColor: const Color(0xFFF1E8D8),
                    backgroundImage: image == null || image.isEmpty
                        ? null
                        : imageProviderForPath(image),
                    child: image == null || image.isEmpty
                        ? Icon(
                            client.role == 'Publisher'
                                ? Icons.apartment_outlined
                                : Icons.person_outline,
                            color: const Color(0xFFC9BDA8),
                          )
                        : null,
                  ),
                  const SizedBox(height: 5),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Text(
                      client.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _ink,
                        fontSize: compact ? 10.5 : 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    client.role,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _muted, fontSize: compact ? 9 : 10.5),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CoverArtistEditResult {
  const _CoverArtistEditResult(this.profile, this.avatarPath);

  final WriterProfile profile;
  final String? avatarPath;
}

class _CoverArtistProfileEditDialog extends StatefulWidget {
  const _CoverArtistProfileEditDialog({
    required this.profile,
    required this.avatarPath,
  });

  final WriterProfile profile;
  final String? avatarPath;

  @override
  State<_CoverArtistProfileEditDialog> createState() =>
      _CoverArtistProfileEditDialogState();
}

class _CoverArtistProfileEditDialogState
    extends State<_CoverArtistProfileEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _about = TextEditingController(text: widget.profile.about);
  late final _specialization = TextEditingController(
    text: widget.profile.designSpecialization,
  );
  late final _artStyle = TextEditingController(text: widget.profile.artStyle);
  late final _services = TextEditingController(
    text: widget.profile.servicesOffered,
  );
  late final _experience = TextEditingController(
    text: widget.profile.yearsOfExperience,
  );
  late final _tools = TextEditingController(text: widget.profile.designTools);
  late final _availability = TextEditingController(
    text: widget.profile.workAvailability,
  );
  late final _customRequests = TextEditingController(
    text: widget.profile.acceptsCustomRequests,
  );
  late final _pricing = TextEditingController(
    text: widget.profile.pricingPackages,
  );
  late final _deliveryTime = TextEditingController(
    text: widget.profile.averageDeliveryTime,
  );
  late final _revisionPolicy = TextEditingController(
    text: widget.profile.revisionPolicy,
  );
  late String? _avatarPath = widget.avatarPath;
  bool _pickingAvatar = false;

  @override
  void dispose() {
    _name.dispose();
    _about.dispose();
    _specialization.dispose();
    _artStyle.dispose();
    _services.dispose();
    _experience.dispose();
    _tools.dispose();
    _availability.dispose();
    _customRequests.dispose();
    _pricing.dispose();
    _deliveryTime.dispose();
    _revisionPolicy.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    setState(() => _pickingAvatar = true);
    try {
      final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
      if (image != null && mounted) setState(() => _avatarPath = image.path);
    } finally {
      if (mounted) setState(() => _pickingAvatar = false);
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final profile = widget.profile;
    Navigator.of(context).pop(
      _CoverArtistEditResult(
        WriterProfile(
          name: _name.text.trim(),
          accountId: profile.accountId,
          goodreads: profile.goodreads,
          facebook: profile.facebook,
          instagram: profile.instagram,
          website: profile.website,
          about: _about.text.trim(),
          profileImagePath: _avatarPath,
          designSpecialization: _specialization.text.trim(),
          artStyle: _artStyle.text.trim(),
          servicesOffered: _services.text.trim(),
          yearsOfExperience: _experience.text.trim(),
          designTools: _tools.text.trim(),
          workAvailability: _availability.text.trim(),
          acceptsCustomRequests: _customRequests.text.trim(),
          pricingPackages: _pricing.text.trim(),
          averageDeliveryTime: _deliveryTime.text.trim(),
          revisionPolicy: _revisionPolicy.text.trim(),
          isWriter: profile.isWriter,
          isPublisher: profile.isPublisher,
          isCoverArtist: profile.isCoverArtist,
          books: profile.books,
          followerIds: profile.followerIds,
          workedWith: profile.workedWith,
          linkedBooks: profile.linkedBooks,
          followers: profile.followers,
          following: profile.following,
          isFollowing: profile.isFollowing,
          ratingAverage: profile.ratingAverage,
          ratingCount: profile.ratingCount,
          publishers: profile.publishers,
        ),
        _avatarPath,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: const Color(0xFFFFFCF7),
    insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 9, 10, 9),
            decoration: const BoxDecoration(
              color: _ink,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Edit Profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ],
            ),
          ),
          Flexible(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: const Color(0xFFFFF8EA),
                          backgroundImage: _avatarPath == null
                              ? null
                              : imageProviderForPath(_avatarPath!),
                          child: _avatarPath == null
                              ? const Icon(
                                  Icons.person_outline,
                                  color: _gold,
                                  size: 27,
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Profile picture',
                            style: TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _pickingAvatar ? null : _pickAvatar,
                          icon: Icon(
                            _pickingAvatar
                                ? Icons.hourglass_top
                                : Icons.photo_library_outlined,
                          ),
                          label: Text(_pickingAvatar ? 'Loading...' : 'Change'),
                          style: TextButton.styleFrom(foregroundColor: _ink),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _editField(
                      label: 'Name',
                      controller: _name,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Name is required'
                          : null,
                      capitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'About the Artist',
                      hint: 'A short introduction and your creative approach.',
                      controller: _about,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'Design Specialization',
                      hint: 'Fantasy, Romance, Thriller, Horror, Sci-Fi...',
                      controller: _specialization,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'Art Style',
                      hint:
                          'Minimalist, illustrated, typography-based, vintage...',
                      controller: _artStyle,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'Services Offered',
                      hint:
                          'Front cover, back cover, full-wrap, ebook, audiobook...',
                      controller: _services,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'Years of Experience',
                      hint: 'How long you have worked in cover design.',
                      controller: _experience,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'Design Tools',
                      hint: 'Photoshop, Illustrator, Canva, Procreate...',
                      controller: _tools,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'Work Availability',
                      hint: 'Available or unavailable for new projects.',
                      controller: _availability,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'Custom Design Requests',
                      hint: 'Do you accept personalized design requests?',
                      controller: _customRequests,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'Pricing & Packages',
                      hint: 'Example: 2000-5000 tk',
                      controller: _pricing,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'Average Delivery Time',
                      hint: 'How long a typical cover takes to complete.',
                      controller: _deliveryTime,
                    ),
                    const SizedBox(height: 13),
                    _editField(
                      label: 'Revision Policy',
                      hint: 'Number of revisions and any conditions.',
                      controller: _revisionPolicy,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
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
                    onPressed: _save,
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

  Widget _editField({
    required String label,
    required TextEditingController controller,
    String? hint,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.sentences,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    textCapitalization: capitalization,
    minLines: maxLines == 1 ? 1 : maxLines,
    maxLines: maxLines,
    validator: validator,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: maxLines > 1,
      filled: true,
      fillColor: const Color(0xFFFFFCF7),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _ink, width: 1.3),
      ),
    ),
  );
}

class _ArtistCoversSeeAllScreen extends StatelessWidget {
  const _ArtistCoversSeeAllScreen({
    required this.artistName,
    required this.covers,
  });

  final String artistName;
  final List<CoverDesign> covers;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<NovellyThemeData>(
    valueListenable: NovellyThemeController.instance,
    builder: (context, theme, _) => Scaffold(
      backgroundColor: theme.paperColor,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: theme.gradientColors,
          ),
        ),
        child: Column(
          children: [
            NovellyTopBar(
              theme: theme,
              title: '$artistName · Covers',
              showBack: true,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final mobile = constraints.maxWidth < 600;
                  final padding = mobile ? 14.0 : 20.0;
                  final gridWidth = constraints.maxWidth - padding * 2;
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
                    padding: EdgeInsets.fromLTRB(padding, 16, padding, 24),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: spacing,
                      mainAxisSpacing: mobile ? 16 : 20,
                      childAspectRatio: aspectRatio,
                    ),
                    itemCount: covers.length,
                    itemBuilder: (context, index) {
                      final cover = covers[index];
                      final subtitle =
                          '${cover.author}${cover.year.isEmpty ? '' : ' · ${cover.year}'}';
                      return BookStoreCard(
                        title: cover.title,
                        author: subtitle,
                        imagePath: cover.imageUrl,
                        imageBytes: cover.imageBytes,
                        theme: theme,
                        compact: mobile,
                        onTap: () => showCoverViewer(context, cover),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ArtistClientsSeeAllScreen extends StatelessWidget {
  const _ArtistClientsSeeAllScreen({
    required this.artistName,
    required this.clients,
  });

  final String artistName;
  final List<LinkedProfile> clients;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<NovellyThemeData>(
    valueListenable: NovellyThemeController.instance,
    builder: (context, theme, _) => Scaffold(
      backgroundColor: theme.paperColor,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: theme.gradientColors,
          ),
        ),
        child: Column(
          children: [
            NovellyTopBar(
              theme: theme,
              title: '$artistName · Worked With',
              showBack: true,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                itemCount: clients.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final client = clients[index];
                  final image = client.imageUrl;
                  return ListTile(
                    tileColor: theme.cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: theme.inkColor.withValues(alpha: 0.14),
                      ),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFF1E8D8),
                      backgroundImage: image == null || image.isEmpty
                          ? null
                          : imageProviderForPath(image),
                      child: image == null || image.isEmpty
                          ? const Icon(Icons.person_outline, color: _ink)
                          : null,
                    ),
                    title: Text(
                      client.name,
                      style: TextStyle(
                        color: theme.inkColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      client.role,
                      style: TextStyle(color: theme.mutedColor),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: theme.mutedColor,
                    ),
                    onTap: () => openProfileByUid(context, client.uid),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ArtistLinkedBooksSeeAllScreen extends StatelessWidget {
  const _ArtistLinkedBooksSeeAllScreen({
    required this.artistName,
    required this.books,
  });

  final String artistName;
  final List<LinkedBook> books;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<NovellyThemeData>(
    valueListenable: NovellyThemeController.instance,
    builder: (context, theme, _) => Scaffold(
      backgroundColor: theme.paperColor,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: theme.gradientColors,
          ),
        ),
        child: Column(
          children: [
            NovellyTopBar(
              theme: theme,
              title: '$artistName · Published Covers',
              showBack: true,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                itemCount: books.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final book = books[index];
                  return ListTile(
                    tileColor: theme.cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: theme.inkColor.withValues(alpha: 0.14),
                      ),
                    ),
                    title: Text(
                      book.title,
                      style: TextStyle(
                        color: theme.inkColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      book.authorName,
                      style: TextStyle(color: theme.mutedColor),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: theme.mutedColor,
                    ),
                    onTap: () => openProfileByUid(context, book.authorUid),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
