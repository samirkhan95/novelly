import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/book_api.dart';
import '../social/profile_picker.dart';
import '../widgets/book_store_card.dart';
import '../widgets/image_provider_for_path.dart';
import '../widgets/novelly_top_bar.dart';
import '../theme/theme_controller.dart';
import 'book_detail.dart';
import 'novelly_bottom_navigation.dart';
import 'writer_profile.dart';

// Authentic Boi Mela green/teal accent matching #1a454f
const Color _boiMelaGreen = Color(0xFF1A454F);
const Color _deepTealInk = Color(0xFF12343B);

class MyBookScreen extends StatefulWidget {
  const MyBookScreen({super.key});

  @override
  State<MyBookScreen> createState() => _MyBookScreenState();
}

class _MyBookScreenState extends State<MyBookScreen> {
  final _formKey = GlobalKey<FormState>();
  final _search = TextEditingController();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _pages = TextEditingController();
  final _goodreads = TextEditingController();
  final _isbn = TextEditingController();
  final _publication = TextEditingController();
  String? _publisherUid;
  String _publisherPickedName = '';
  PickedProfile? _coverArtist;
  final BookApi _bookApi = BookApi();
  final List<_MyBook> _books = [];
  String _query = '';
  String _selectedShelf = 'All';
  String? _genre;
  String? _imagePath;
  String? _existingImagePath;
  Uint8List? _existingImageBytes;
  String? _editingBookId;
  bool _adding = false;

  static const List<String> _shelves = [
    'All',
    'Currently Reading',
    'Want to Read',
    'Completed',
    'Cover Ideas',
  ];

  @override
  void initState() {
    super.initState();
    _publication.addListener(() {
      // Typing a different name than the one picked drops the link.
      if (_publisherUid != null &&
          _publication.text.trim() != _publisherPickedName) {
        setState(() => _publisherUid = null);
      }
    });
    final cached = _bookApi.cachedMyBooks();
    if (cached != null) _books.addAll(cached.map(_myBookFromRemote));
    _loadBooks();
  }

  Future<void> _pickPublisher() async {
    final picked = await pickRegisteredProfile(
      context,
      role: 'Publisher',
      title: 'Choose a registered publisher',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _publisherPickedName = picked.name;
      _publication.text = picked.name;
      _publisherUid = picked.uid;
    });
  }

  Future<void> _pickCoverArtist() async {
    final picked = await pickRegisteredProfile(
      context,
      role: 'Cover Artist',
      title: 'Choose the cover artist',
    );
    if (picked == null || !mounted) return;
    setState(() => _coverArtist = picked);
  }

  /// Lets the author link (or unlink) a book they already added.
  Future<void> _editLinks(_MyBook book) async {
    final id = book.id;
    if (id == null) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Link this book'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'publisher'),
            child: const Text('Choose registered publisher'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'no-publisher'),
            child: const Text('Remove publisher link'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'artist'),
            child: const Text('Choose cover artist'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'no-artist'),
            child: const Text('Remove cover artist link'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    String? publisherUid;
    String? coverArtistUid;
    if (choice == 'publisher' || choice == 'artist') {
      final picked = await pickRegisteredProfile(
        context,
        role: choice == 'publisher' ? 'Publisher' : 'Cover Artist',
        title: choice == 'publisher'
            ? 'Choose a registered publisher'
            : 'Choose the cover artist',
      );
      if (picked == null || !mounted) return;
      if (choice == 'publisher') {
        publisherUid = picked.uid;
      } else {
        coverArtistUid = picked.uid;
      }
    } else if (choice == 'no-publisher') {
      publisherUid = '';
    } else {
      coverArtistUid = '';
    }
    try {
      await _bookApi.setBookLinks(
        id,
        publisherUid: publisherUid,
        coverArtistUid: coverArtistUid,
      );
      await _loadBooks();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Links updated.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update links: $error')),
      );
    }
  }

  /// Loads this user's saved books from the database.
  Future<void> _loadBooks() async {
    try {
      final fetched = await _bookApi.fetchMyBooks();
      if (!mounted) return;
      setState(() {
        _books
          ..clear()
          ..addAll(fetched.map(_myBookFromRemote));
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load your books: $error')),
      );
    }
  }

  _MyBook _myBookFromRemote(RemoteBook book) => _MyBook(
    id: book.id,
    title: book.title,
    description: book.description,
    pageCount: book.pageCount,
    genre: book.genre,
    isbn: book.isbn,
    publication: book.publication,
    goodreadsLink: book.goodreadsLink,
    shelfCategory: book.shelfCategory.isEmpty
        ? 'Currently Reading'
        : book.shelfCategory,
    status: book.status,
    imagePath: book.imageUrl,
    imageBytes: book.imageBase64 == null
        ? null
        : base64Decode(book.imageBase64!),
  );

  @override
  void dispose() {
    _search.dispose();
    _title.dispose();
    _description.dispose();
    _pages.dispose();
    _goodreads.dispose();
    _isbn.dispose();
    _publication.dispose();
    super.dispose();
  }

  List<_MyBook> get _visibleBooks {
    var filtered = _books
        .where(
          (book) => book.title.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();
    if (_selectedShelf != 'All') {
      filtered = filtered
          .where((b) => b.shelfCategory.startsWith(_selectedShelf))
          .toList();
    }
    return filtered;
  }

  Future<void> _deleteBook(_MyBook book) async {
    final id = book.id;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this book?'),
        content: Text(
          '“${book.title}” will be removed permanently'
          '${book.status == 'published' ? ', along with its reviews' : ''}. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _bookApi.deleteBook(id);
      if (!mounted) return;
      setState(() => _books.removeWhere((item) => item.id == id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Book deleted.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete the book: $error')),
      );
    }
  }

  Future<void> _publishBook(_MyBook book) async {
    final id = book.id;
    if (id == null || book.status == 'published') return;
    try {
      await _bookApi.publishBook(id);
      if (!mounted) return;
      await _loadBooks();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Book published.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not publish the book: $error')),
      );
    }
  }

  Future<void> _showBookOptions(_MyBook book) async {
    if (book.id == null) return;
    final theme = NovellyThemeController.instance.value;
    final isPublished = book.status == 'published';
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
                book.title,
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
                  color: theme.isDark ? theme.accentGold : _boiMelaGreen,
                ),
                title: Text(
                  'Edit',
                  style: TextStyle(
                    color: theme.inkColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => Navigator.pop(sheetContext, 'edit'),
              ),
              if (!isPublished)
                ListTile(
                  leading: Icon(
                    Icons.publish_rounded,
                    color: theme.isDark ? theme.accentGold : _boiMelaGreen,
                  ),
                  title: Text(
                    'Publish This Book',
                    style: TextStyle(
                      color: theme.inkColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'publish'),
                ),
              ListTile(
                leading: Icon(
                  Icons.link_rounded,
                  color: theme.isDark ? theme.accentGold : _boiMelaGreen,
                ),
                title: Text(
                  'Publisher & cover artist',
                  style: TextStyle(
                    color: theme.inkColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => Navigator.pop(sheetContext, 'links'),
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
      _startEditingBook(book);
    } else if (choice == 'publish') {
      await _publishBook(book);
    } else if (choice == 'links') {
      await _editLinks(book);
    } else if (choice == 'delete') {
      await _deleteBook(book);
    }
  }

  void _startEditingBook(_MyBook book) {
    setState(() {
      _editingBookId = book.id;
      _title.text = book.title;
      _description.text = book.description;
      _pages.text = book.pageCount?.toString() ?? '';
      _goodreads.text = book.goodreadsLink;
      _isbn.text = book.isbn;
      _publication.text = book.publication;
      _genre = book.genre;
      _imagePath = null;
      _existingImagePath = book.imagePath;
      _existingImageBytes = book.imageBytes;
      _publisherUid = null;
      _publisherPickedName = '';
      _coverArtist = null;
      _adding = true;
    });
  }

  void _clearForm() {
    _editingBookId = null;
    _adding = false;
    _title.clear();
    _description.clear();
    _pages.clear();
    _goodreads.clear();
    _isbn.clear();
    _publisherUid = null;
    _publisherPickedName = '';
    _publication.clear();
    _coverArtist = null;
    _genre = null;
    _imagePath = null;
    _existingImagePath = null;
    _existingImageBytes = null;
  }

  Future<void> _openBook(_MyBook book) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookDetailScreen(
          book: BookDetail(
            id: book.id,
            title: book.title,
            author: WriterProfileScreen.currentUser.name,
            rating: 0,
            pageCount: book.pageCount,
            genres: book.genre == null ? const [] : [book.genre!],
            description: book.description,
            coverImagePath: book.imagePath,
            coverImageBytes: book.imageBytes,
            isPublished: book.status == 'published',
            canPublish: book.id != null,
            reviews: const [],
            isbn: book.isbn,
            publication: book.publication,
            goodreadsLink: book.goodreadsLink,
          ),
        ),
      ),
    );
    if (mounted) _loadBooks();
  }

  Future<void> _saveBook() async {
    if (!_formKey.currentState!.validate()) return;
    final imageFile = _imagePath == null ? null : XFile(_imagePath!);
    final imageBytes = imageFile == null ? null : await imageFile.readAsBytes();
    final book = _MyBook(
      title: _title.text.trim(),
      description: _description.text.trim(),
      pageCount: int.tryParse(_pages.text.trim()),
      genre: _genre,
      isbn: _isbn.text.trim(),
      publication: _publication.text.trim(),
      goodreadsLink: _goodreads.text.trim(),
      imagePath: _imagePath,
      imageBytes: imageBytes,
      shelfCategory: _selectedShelf == 'All'
          ? 'Currently Reading'
          : _selectedShelf,
    );
    final editingId = _editingBookId;
    try {
      final saved = editingId != null
          ? await _bookApi.updateBook(
              id: editingId,
              title: book.title,
              description: book.description,
              pageCount: book.pageCount,
              genre: book.genre,
              isbn: book.isbn,
              publication: book.publication,
              goodreadsLink: book.goodreadsLink,
              shelfCategory: book.shelfCategory,
              imageBase64: imageBytes == null ? null : base64Encode(imageBytes),
              imageContentType: imageFile?.mimeType ?? 'image/jpeg',
            )
          : await _bookApi.createBook(
              title: book.title,
              description: book.description,
              pageCount: book.pageCount,
              genre: book.genre,
              isbn: book.isbn,
              publication: book.publication,
              goodreadsLink: book.goodreadsLink,
              shelfCategory: book.shelfCategory,
              imageBase64: imageBytes == null ? null : base64Encode(imageBytes),
              imageContentType: imageFile?.mimeType ?? 'image/jpeg',
              publisherUid: _publisherUid,
              coverArtistUid: _coverArtist?.uid,
            );
      final persistedBook = _myBookFromRemote(saved);
      if (!mounted) return;
      setState(() {
        if (editingId != null) {
          final index = _books.indexWhere((b) => b.id == editingId);
          if (index != -1) {
            _books[index] = persistedBook;
          } else {
            _books.insert(0, persistedBook);
          }
        } else {
          _books.insert(0, persistedBook);
        }
        _search.clear();
        _query = '';
        _clearForm();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save the book: $error')),
      );
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          editingId != null
              ? 'Book updated.'
              : 'Book saved as a private draft.',
        ),
      ),
    );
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
                final compact = constraints.maxWidth < 600;
                final horizontalPadding = (constraints.maxWidth * 0.05).clamp(
                  compact ? 16.0 : 20.0,
                  38.0,
                );
                return Column(
                  children: [
                    NovellyTopBar(
                      theme: theme,
                      title: 'My Book',
                      showBack: _adding,
                      onBack: () => setState(_clearForm),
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
                                  18,
                                  horizontalPadding,
                                  0,
                                ),
                                child: _adding
                                    ? _addBookForm(compact, theme)
                                    : _bookList(compact, theme),
                              ),
                            ),
                            if (!_adding)
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  horizontalPadding,
                                  compact ? 7 : 10,
                                  horizontalPadding,
                                  compact ? 8 : 10,
                                ),
                                child: _bottomNavigation(compact),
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

  Widget _bottomNavigation(bool compact) => NovellyBottomNavigation(
    libraryLabel: WriterProfileScreen.currentUser.isPublisher
        ? 'My Publishing'
        : 'My Book',
    selectedDestination: NovellyNavigationDestination.library,
    compact: compact,
    onDestinationSelected: (destination) {
      handleNovellyNavigation(
        context: context,
        currentDestination: NovellyNavigationDestination.library,
        targetDestination: destination,
      );
    },
  );

  Widget _bookList(bool compact, NovellyThemeData theme) => Column(
    children: [
      _searchField(compact, theme),
      const SizedBox(height: 14),
      _shelvesFilterChips(theme),
      const SizedBox(height: 18),
      _shelfHeaderRow(compact, theme),
      const SizedBox(height: 16),
      Expanded(
        child: RefreshIndicator(
          color: theme.accentGold,
          backgroundColor: theme.cardColor,
          onRefresh: _loadBooks,
          child: _books.isEmpty
              ? LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: constraints.maxHeight,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 48,
                              color: theme.mutedColor.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No books yet. Add a book to get started.',
                              style: TextStyle(
                                color: theme.mutedColor,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : _visibleBooks.isEmpty
              ? LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: constraints.maxHeight,
                      child: Center(
                        child: Text(
                          'No books found',
                          style: TextStyle(color: theme.mutedColor),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                )
              : LayoutBuilder(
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
                      itemCount: _visibleBooks.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: spacing,
                        mainAxisSpacing: compact ? 16 : 20,
                        childAspectRatio: aspectRatio,
                      ),
                      itemBuilder: (context, index) => _shelfBookCard(
                        _visibleBooks[index],
                        theme,
                        compact,
                      ),
                    );
                  },
                ),
        ),
      ),
      const SizedBox(height: 8),
      _bookCollectionCounter(theme),
    ],
  );

  Widget _searchField(bool compact, NovellyThemeData theme) {
    return Container(
      height: compact ? 44 : 50,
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
        controller: _search,
        onChanged: (value) => setState(() => _query = value),
        textAlignVertical: TextAlignVertical.center,
        style: TextStyle(
          color: theme.isDark ? Colors.white : _deepTealInk,
          fontSize: compact ? 15 : 17,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Search your books...',
          hintStyle: TextStyle(
            color: theme.mutedColor.withValues(alpha: 0.8),
            fontSize: compact ? 14.5 : 16.5,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: theme.isDark ? theme.accentGold : _boiMelaGreen,
            size: compact ? 20 : 23,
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

  Widget _shelvesFilterChips(NovellyThemeData theme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _shelves.map((shelf) {
          final selected = _selectedShelf == shelf;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _selectedShelf = shelf),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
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
                  shelf,
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : (theme.isDark
                              ? const Color(0xFFD2E3E8)
                              : _deepTealInk),
                    fontSize: 12,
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

  Widget _shelfHeaderRow(bool compact, NovellyThemeData theme) {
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
                      theme.isDark ? theme.deepInkColor : _boiMelaGreen,
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Personal Bookshelf',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.isDark ? Colors.white : _deepTealInk,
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
                  '${_visibleBooks.length}',
                  style: TextStyle(
                    color: theme.isDark ? theme.accentGold : _deepTealInk,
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
            onTap: () => setState(() => _adding = true),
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
                  colors: [Color(0xFF1F535E), _deepTealInk],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: theme.accentGold.withValues(alpha: 0.55),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _deepTealInk.withValues(alpha: 0.22),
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
                    'Add Book',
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

  Widget _shelfBookCard(
    _MyBook book,
    NovellyThemeData theme,
    bool compact,
  ) {
    final authorLabel = book.publication.trim().isNotEmpty
        ? book.publication.trim()
        : WriterProfileScreen.currentUser.name;
    final card = BookStoreCard(
      title: book.title,
      author: authorLabel,
      imagePath: book.imagePath,
      imageBytes: book.imageBytes,
      theme: theme,
      compact: compact,
      onTap: () => _openBook(book),
    );
    if (book.id == null) return card;
    return GestureDetector(
      onLongPress: () => _showBookOptions(book),
      child: card,
    );
  }

  Widget _bookCollectionCounter(NovellyThemeData theme) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(
        child: Divider(
          color: theme.isDark
              ? _boiMelaGreen.withValues(alpha: 0.4)
              : _boiMelaGreen.withValues(alpha: 0.25),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_stories_rounded, size: 15, color: theme.accentGold),
            const SizedBox(width: 6),
            Text(
              '${_books.length} Books',
              style: TextStyle(
                color: theme.isDark ? theme.accentGold : _boiMelaGreen,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
      Flexible(
        child: Divider(
          color: theme.isDark
              ? _boiMelaGreen.withValues(alpha: 0.4)
              : _boiMelaGreen.withValues(alpha: 0.25),
        ),
      ),
    ],
  );

  Widget _addBookForm(bool compact, NovellyThemeData theme) {
    final isEditing = _editingBookId != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEditing ? 'Edit Book' : 'Add a New Book',
          style: TextStyle(
            color: theme.isDark ? Colors.white : _deepTealInk,
            fontFamily: 'Georgia',
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      const SizedBox(height: 14),
      Expanded(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        _formField(
                          Icons.menu_book_rounded,
                          'Title',
                          'Enter book title',
                          _title,
                          theme,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Enter a book title'
                              : null,
                        ),
                        _formField(
                          Icons.description_outlined,
                          'Description',
                          'Write description',
                          _description,
                          theme,
                          lines: 3,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  _imagePicker(compact, theme),
                ],
              ),
              _formField(
                Icons.sell_outlined,
                'Genre',
                'Select genre',
                null,
                theme,
              ),
              _formField(
                Icons.auto_stories_outlined,
                'Page',
                'Enter number of pages',
                _pages,
                theme,
                keyboard: TextInputType.number,
              ),
              _formField(
                Icons.link_rounded,
                'Goodreads Link',
                'Paste goodreads link',
                _goodreads,
                theme,
              ),
              _formField(
                Icons.tag_rounded,
                'ISBN Number',
                'Enter ISBN number',
                _isbn,
                theme,
              ),
              _formField(
                Icons.apartment_rounded,
                'Publication',
                'Enter publication name',
                _publication,
                theme,
              ),
              if (!isEditing) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      TextButton.icon(
                        onPressed: _pickPublisher,
                        icon: const Icon(Icons.search, size: 18),
                        label: const Text('Choose registered publisher'),
                      ),
                      if (_publisherUid != null)
                        Text(
                          '✓ Linked: appears on their profile',
                          style: TextStyle(color: theme.mutedColor, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      TextButton.icon(
                        onPressed: _pickCoverArtist,
                        icon: const Icon(Icons.palette_outlined, size: 18),
                        label: Text(
                          _coverArtist == null
                              ? 'Cover by (optional)'
                              : 'Cover by ${_coverArtist!.name}',
                        ),
                      ),
                      if (_coverArtist != null)
                        IconButton(
                          tooltip: 'Remove cover artist',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() => _coverArtist = null),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              if (isEditing)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () => setState(_clearForm),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.isDark
                                ? Colors.white
                                : _deepTealInk,
                            side: BorderSide(
                              color: _boiMelaGreen.withValues(alpha: 0.45),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _saveBook,
                          icon: const Icon(Icons.save_outlined, size: 20),
                          label: const Text('Save Changes'),
                          style: FilledButton.styleFrom(
                            backgroundColor: _boiMelaGreen,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _saveBook,
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    label: const Text('Add Book'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _boiMelaGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    ],
  );
  }

  Widget _imagePicker(bool compact, NovellyThemeData theme) {
    final ImageProvider? previewImage = _imagePath != null
        ? imageProviderForPath(_imagePath!)
        : _existingImageBytes != null
        ? MemoryImage(_existingImageBytes!)
        : _existingImagePath != null && _existingImagePath!.isNotEmpty
        ? imageProviderForPath(_existingImagePath!)
        : null;
    return InkWell(
      onTap: _pickImage,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: compact ? 84 : 100,
        height: 114,
        decoration: BoxDecoration(
          color: theme.isDark
              ? const Color(0xFF11262B)
              : const Color(0xFFFAFBFB),
          border: Border.all(
            color: _boiMelaGreen.withValues(alpha: 0.5),
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(12),
          image: previewImage == null
              ? null
              : DecorationImage(image: previewImage, fit: BoxFit.cover),
        ),
        child: previewImage == null
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  color: theme.accentGold,
                  size: 26,
                ),
                const SizedBox(height: 6),
                Text(
                  'Add Image',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: theme.accentGold,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            )
          : null,
      ),
    );
  }

  Widget _formField(
    IconData icon,
    String label,
    String hint,
    TextEditingController? controller,
    NovellyThemeData theme, {
    int lines = 1,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          margin: const EdgeInsets.only(right: 11),
          decoration: BoxDecoration(
            color: theme.isDark
                ? const Color(0xFF15333B)
                : const Color(0xFFE8F1F2),
            shape: BoxShape.circle,
            border: Border.all(
              color: _boiMelaGreen.withValues(alpha: 0.3),
              width: 0.8,
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color: theme.isDark ? theme.accentGold : _boiMelaGreen,
          ),
        ),
        Expanded(
          child: label == 'Genre'
              ? DropdownButtonFormField<String>(
                  initialValue: _genre,
                  decoration: _fieldDecoration(label, hint, theme),
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: theme.isDark ? Colors.white70 : _deepTealInk,
                  ),
                  dropdownColor: theme.isDark
                      ? const Color(0xFF11262B)
                      : const Color(0xFFFAFBFB),
                  items:
                      const [
                            'Fantasy',
                            'Fiction',
                            'Mystery',
                            'Romance',
                            'Science Fiction',
                            'Non-fiction',
                          ]
                          .map(
                            (genre) => DropdownMenuItem(
                              value: genre,
                              child: Text(
                                genre,
                                style: TextStyle(
                                  color: theme.isDark
                                      ? Colors.white
                                      : _deepTealInk,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                  onChanged: (value) => setState(() => _genre = value),
                )
              : TextFormField(
                  controller: controller,
                  validator: validator,
                  keyboardType: keyboard,
                  maxLines: lines,
                  style: TextStyle(
                    color: theme.isDark ? Colors.white : _deepTealInk,
                  ),
                  decoration: _fieldDecoration(label, hint, theme),
                ),
        ),
      ],
    ),
  );

  InputDecoration _fieldDecoration(
    String label,
    String hint,
    NovellyThemeData theme,
  ) => InputDecoration(
    labelText: label,
    hintText: hint,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    filled: true,
    fillColor: theme.isDark ? const Color(0xFF11262B) : const Color(0xFFFAFBFB),
    labelStyle: TextStyle(
      color: theme.isDark ? Colors.white : _deepTealInk,
      fontFamily: 'Georgia',
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
    ),
    hintStyle: TextStyle(
      color: theme.mutedColor.withValues(alpha: 0.75),
      fontSize: 13,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: theme.isDark
            ? _boiMelaGreen.withValues(alpha: 0.5)
            : _boiMelaGreen.withValues(alpha: 0.22),
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: theme.isDark
            ? _boiMelaGreen.withValues(alpha: 0.5)
            : _boiMelaGreen.withValues(alpha: 0.22),
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _boiMelaGreen, width: 1.5),
    ),
  );
}

class _MyBook {
  const _MyBook({
    this.id,
    required this.title,
    this.description = '',
    this.pageCount,
    this.genre,
    this.isbn = '',
    this.publication = '',
    this.goodreadsLink = '',
    this.imagePath,
    this.imageBytes,
    this.shelfCategory = 'Currently Reading',
    this.status = 'draft',
  });

  final String? id;
  final String title;
  final String description;
  final int? pageCount;
  final String? genre;
  final String isbn;
  final String publication;
  final String goodreadsLink;
  final String? imagePath;
  final Uint8List? imageBytes;
  final String shelfCategory;
  final String status;
}
