import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/review_model.dart';
import '../../../data/models/work_model.dart';
import '../../../routes/app_routes.dart';
import '../../../services/auth_service.dart';
import '../../../services/book_service.dart';
import '../../../services/locale_service.dart';
import '../../../services/reading_prefs_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart' as app_theme;
import '../controllers/reader_controller.dart';

/// Halaman baca khusus untuk Puisi.
/// Menampilkan puisi utuh dengan tipografi estetis, tanpa navigasi bab.
/// Tanpa tombol aksi (Sukai, Bagikan, Simpan) untuk fokus membaca.
/// Pengaturan: tema warna (Putih Klasik, Kertas Krem, Mode Malam) + Bahasa.
/// Ulasan & Rating terintegrasi di bagian bawah.
class PoetryReaderView extends GetView<ReaderController> {
  final WorkModel work;

  const PoetryReaderView({super.key, required this.work});

  @override
  Widget build(BuildContext context) {
    // Catat riwayat baca puisi ke database (best-effort, sekali per buka).
    // Menggunakan WorkModel.id sebagai bookId karena puisi disimpan sebagai BookModel
    // dengan ID yang sama di tabel `books`.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bookService = Get.find<BookService>();
      bookService.recordReading(bookId: work.id, totalChapters: 1);
    });

    return Obx(
      () {
        final prefs = Get.find<ReadingPrefsService>();
        final poetryColors = prefs.poetryTheme.value;
        final themeColor = _getThemeColor(work.tags);

        return Scaffold(
          backgroundColor: poetryColors.background,
          appBar: AppBar(
            backgroundColor: poetryColors.background,
            elevation: 0,
            foregroundColor: poetryColors.textColor,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Get.back(),
            ),
            actions: [
              // Tombol Pengaturan (Tema Warna & Bahasa) - konsisten dengan novel reader
              IconButton(
                icon: const Icon(Icons.text_fields_rounded),
                tooltip: 'reader_poetry_theme_tooltip'.tr,
                onPressed: () => _openPoetrySettings(context),
              ),
            ],
            flexibleSpace: _buildAppBarGradient(themeColor),
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                controller: controller.scrollController,
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  32 + MediaQuery.of(context).padding.bottom,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Badge kategori
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: themeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: themeColor.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.format_quote_rounded, size: 14, color: themeColor),
                              const SizedBox(width: 6),
                              Text(
                                'Puisi',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: themeColor,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Judul Puisi
                        Flexible(
                          child: Text(
                            work.title,
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: poetryColors.textColor,
                              height: 1.3,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Penulis
                        if (work.authorName != null) ...[
                          Text(
                            'Oleh ${work.authorName}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: poetryColors.textColor.withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],

                        // Tag (dipindah ke atas, di bawah info penulis)
                        if (work.tags.isNotEmpty) ...[
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: work.tags.map((tag) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: themeColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: themeColor.withValues(alpha: 0.2)),
                                ),
                                child: Text(
                                  tag,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: themeColor,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Garis pemisah estetis
                        _buildDivider(themeColor),
                        const SizedBox(height: 24),

                        // Isi Puisi — responsif, tidak overflow
                        Flexible(
                          child: Container(
                            width: double.infinity,
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth - 40,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                            decoration: BoxDecoration(
                              color: poetryColors.background,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: themeColor.withValues(alpha: 0.15),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: themeColor.withValues(alpha: 0.04),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: SelectableText(
                              work.content,
                              textAlign: TextAlign.left,
                              style: controller.fontTextStyle(
                                fontSize: controller.fontSize.value + 2,
                                color: poetryColors.textColor,
                                height: 2.0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ===== ULASAN & RATING =====
                        _ReviewsRatingSection(
                          workId: work.id,
                          themeColor: themeColor,
                          poetryColors: poetryColors,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildAppBarGradient(Color themeColor) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            themeColor.withValues(alpha: 0.15),
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }

  Widget _buildDivider(Color themeColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 1.5,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                themeColor.withValues(alpha: 0.5),
              ],
            ),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        const SizedBox(width: 12),
        Icon(
          Icons.format_quote_rounded,
          size: 18,
          color: themeColor.withValues(alpha: 0.5),
        ),
        const SizedBox(width: 12),
        Container(
          width: 40,
          height: 1.5,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                themeColor.withValues(alpha: 0.5),
                Colors.transparent,
              ],
            ),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ],
    );
  }

  void _openPoetrySettings(BuildContext context) {
    Get.bottomSheet(
      const _PoetryReaderSettingsSheet(),
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
  }

  Color _getThemeColor(List<String> tags) {
    if (tags.isEmpty) return AppColors.badgePuisi;
    final tag = tags.first.toLowerCase();
    if (tag.contains('cinta') || tag.contains('romantis') || tag.contains('love')) {
      return const Color(0xFFE91E63);
    }
    if (tag.contains('malam') || tag.contains('gelap') || tag.contains('night')) {
      return const Color(0xFF673AB7);
    }
    if (tag.contains('alam') || tag.contains('nature') || tag.contains('hijau')) {
      return const Color(0xFF4CAF50);
    }
    if (tag.contains('sedih') || tag.contains('galau') || tag.contains('duka')) {
      return const Color(0xFF2196F3);
    }
    if (tag.contains('harapan') || tag.contains('semangat') || tag.contains('motivasi')) {
      return const Color(0xFFFF9800);
    }
    return AppColors.badgePuisi;
  }
}

/// Section Ulasan & Rating di bagian bawah halaman baca puisi
class _ReviewsRatingSection extends StatefulWidget {
  final String workId;
  final Color themeColor;
  final app_theme.ReaderTheme poetryColors;

  const _ReviewsRatingSection({
    required this.workId,
    required this.themeColor,
    required this.poetryColors,
  });

  @override
  State<_ReviewsRatingSection> createState() => _ReviewsRatingSectionState();
}

class _ReviewsRatingSectionState extends State<_ReviewsRatingSection> {
  final BookService bookService = Get.find<BookService>();
  late Future<Map<String, dynamic>> reviewsFuture;

  @override
  void initState() {
    super.initState();
    reviewsFuture = loadReviewsAndRating();
  }

  Future<Map<String, dynamic>> loadReviewsAndRating() async {
    try {
      final reviews = await bookService.getReviews(widget.workId);
      double avgRating = 0.0;
      if (reviews.isNotEmpty) {
        final sum = reviews.fold<int>(0, (sum, r) => sum + r.rating);
        avgRating = sum / reviews.length;
      }
      return {
        'reviews': reviews,
        'avgRating': avgRating,
        'reviewCount': reviews.length,
      };
    } catch (e) {
      return {
        'reviews': <ReviewModel>[],
        'avgRating': 0.0,
        'reviewCount': 0,
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: reviewsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return buildLoadingState();
        }

        final reviews = (snapshot.data?['reviews'] as List<ReviewModel>?) ?? [];
        final avgRating = (snapshot.data?['avgRating'] as double?) ?? 0.0;
        final reviewCount = (snapshot.data?['reviewCount'] as int?) ?? 0;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: widget.poetryColors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.themeColor.withValues(alpha: 0.15),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.themeColor.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Rating & Ulasan + Tombol Tulis Ulasan
              Row(
                children: [
                  Icon(Icons.rate_review_rounded, size: 20, color: widget.themeColor),
                  const SizedBox(width: 8),
                  Text(
                    'Ulasan & Rating',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: widget.poetryColors.textColor,
                    ),
                  ),
                  const Spacer(),
                  // Tombol Tulis Ulasan (selalu tampil)
                  TextButton.icon(
                    onPressed: () => showAddReviewDialog(context),
                    icon: Icon(Icons.add_rounded, size: 16, color: widget.themeColor),
                    label: Text(
                      'Tulis Ulasan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: widget.themeColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Rating Ringkasan
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Bintang besar + angka
                  Column(
                    children: [
                      Text(
                        avgRating.toStringAsFixed(1),
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: widget.poetryColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: List.generate(5, (index) {
                          return Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: index < avgRating.floor()
                                ? AppColors.accentOrange
                                : (index < avgRating ? AppColors.accentOrange.withValues(alpha: 0.5) : Colors.grey.shade300),
                          );
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(width: 24),

                  // Bar rating breakdown (dengan expand/collapse)
                  Expanded(
                    child: _RatingBreakdownSection(
                      reviews: reviews,
                      reviewCount: reviewCount,
                      themeColor: widget.themeColor,
                      poetryColors: widget.poetryColors,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Text(
                '$reviewCount ulasan',
                style: TextStyle(
                  fontSize: 12,
                  color: widget.poetryColors.textColor.withValues(alpha: 0.5),
                ),
              ),

              // Daftar ulasan
              if (reviews.isNotEmpty) ...[
                const SizedBox(height: 20),
                Divider(color: widget.themeColor.withValues(alpha: 0.15), height: 1),
                const SizedBox(height: 16),
                ...reviews.map((review) => _ReviewTile(
                      review: review,
                      workId: widget.workId,
                      themeColor: widget.themeColor,
                      poetryColors: widget.poetryColors,
                      onReviewDeleted: () {
                        setState(() {
                          reviewsFuture = loadReviewsAndRating();
                        });
                      },
                    )),
              ] else ...[
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'Belum ada ulasan untuk puisi ini',
                    style: TextStyle(
                      fontSize: 13,
                      color: widget.poetryColors.textColor.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget buildLoadingState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: widget.poetryColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.themeColor.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Center(
        child: CircularProgressIndicator(
          color: widget.themeColor,
          strokeWidth: 2,
        ),
      ),
    );
  }

  void showAddReviewDialog(BuildContext context) {
    final TextEditingController commentController = TextEditingController();
    int selectedRating = 5;

    Get.dialog(
      AlertDialog(
        backgroundColor: widget.poetryColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Tulis Ulasan',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: widget.poetryColors.textColor,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Rating selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () => selectedRating = index + 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      Icons.star_rounded,
                      size: 28,
                      color: index < selectedRating ? AppColors.accentOrange : Colors.grey.shade300,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            // Comment field
            TextField(
              controller: commentController,
              maxLines: 4,
              maxLength: 500,
              style: TextStyle(color: widget.poetryColors.textColor),
              decoration: InputDecoration(
                hintText: 'Tulis ulasan Anda...',
                hintStyle: TextStyle(color: widget.poetryColors.textColor.withValues(alpha: 0.4)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: widget.themeColor.withValues(alpha: 0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: widget.themeColor, width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Batal',
              style: TextStyle(color: widget.poetryColors.textColor.withValues(alpha: 0.6)),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final comment = commentController.text.trim();
              if (comment.isEmpty) {
                Get.snackbar('Error', 'Ulasan tidak boleh kosong');
                return;
              }
              final authService = Get.find<AuthService>();
              final user = authService.currentUser.value;
              if (user == null) {
                Get.back();
                Get.toNamed(Routes.LOGIN);
                return;
              }
              final ok = await bookService.addReview(
                bookId: widget.workId,
                rating: selectedRating,
                comment: comment,
                userName: user.name,
              );
              if (ok) {
                Get.back(); // close dialog
                setState(() {
                  reviewsFuture = loadReviewsAndRating();
                });
                Get.snackbar('Berhasil', 'Ulasan terkirim');
              } else {
                Get.snackbar('Gagal', 'Gagal mengirim ulasan');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.themeColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
  }
}

// Expandable rating breakdown section
class _RatingBreakdownSection extends StatefulWidget {
  final List<ReviewModel> reviews;
  final int reviewCount;
  final Color themeColor;
  final app_theme.ReaderTheme poetryColors;

  const _RatingBreakdownSection({
    required this.reviews,
    required this.reviewCount,
    required this.themeColor,
    required this.poetryColors,
  });

  @override
  State<_RatingBreakdownSection> createState() => _RatingBreakdownSectionState();
}

class _RatingBreakdownSectionState extends State<_RatingBreakdownSection> {
  bool isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Ringkasan singkat (selalu tampil)
        Row(
          children: List.generate(5, (index) {
            return Icon(
              Icons.star_rounded,
              size: 14,
              color: index < (widget.reviews.isNotEmpty
                  ? (widget.reviews.fold<int>(0, (sum, r) => sum + r.rating) / widget.reviews.length).floor()
                  : 0)
                  ? AppColors.accentOrange
                  : Colors.grey.shade300,
            );
          }),
        ),
        const SizedBox(height: 8),
        // Tombol expand/collapse
        if (widget.reviewCount > 0)
          GestureDetector(
            onTap: () => setState(() => isExpanded = !isExpanded),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isExpanded ? 'Sembunyikan Detail Rating' : 'Tampilkan Detail Rating',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: widget.themeColor,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: widget.themeColor,
                ),
              ],
            ),
          ),
        // Detail rating (expandable)
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              children: List.generate(5, (i) {
                final star = 5 - i;
                final count = widget.reviews.where((r) => r.rating == star).length;
                final percentage = widget.reviewCount > 0 ? count / widget.reviewCount : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Text('$star', style: TextStyle(fontSize: 11, color: widget.poetryColors.textColor.withValues(alpha: 0.6))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: percentage,
                            minHeight: 6,
                            backgroundColor: widget.themeColor.withValues(alpha: 0.1),
                            valueColor: AlwaysStoppedAnimation<Color>(AppColors.accentOrange),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('$count', style: TextStyle(fontSize: 11, color: widget.poetryColors.textColor.withValues(alpha: 0.6))),
                    ],
                  ),
                );
              }),
            ),
          ),
          crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 300),
        ),
      ],
    );
  }
}

class _ReviewTile extends StatefulWidget {
  final ReviewModel review;
  final String workId;
  final Color themeColor;
  final app_theme.ReaderTheme poetryColors;
  final VoidCallback? onReviewDeleted;

  const _ReviewTile({
    required this.review,
    required this.workId,
    required this.themeColor,
    required this.poetryColors,
    this.onReviewDeleted,
  });

  @override
  State<_ReviewTile> createState() => _ReviewTileState();
}

class _ReviewTileState extends State<_ReviewTile> {
  final BookService bookService = Get.find<BookService>();
  bool isDeleting = false;
  bool isOwnReview = false;
  bool isCommentExpanded = false;

  @override
  void initState() {
    super.initState();
    checkIfOwnReview();
  }

  Future<void> checkIfOwnReview() async {
    final authService = Get.find<AuthService>();
    final user = authService.currentUser.value;
    if (user != null && widget.review.userId == user.id) {
      setState(() => isOwnReview = true);
    }
  }

  Future<void> deleteReview() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text('Hapus Ulasan', style: TextStyle(color: widget.poetryColors.textColor)),
        content: Text('Apakah Anda yakin ingin menghapus ulasan ini?', style: TextStyle(color: widget.poetryColors.textColor)),
        backgroundColor: widget.poetryColors.background,
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('Batal', style: TextStyle(color: widget.poetryColors.textColor)),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => isDeleting = true);
    final ok = await bookService.deleteReview(bookId: widget.workId);
    if (ok) {
      Get.snackbar('Berhasil', 'Ulasan dihapus');
      widget.onReviewDeleted?.call();
    } else {
      Get.snackbar('Gagal', 'Gagal menghapus ulasan');
    }
    setState(() => isDeleting = false);
  }

  bool get _isLongComment => widget.review.comment.length > 200;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: widget.themeColor.withValues(alpha: 0.2),
                child: Text(
                  widget.review.name.isNotEmpty ? widget.review.name[0].toUpperCase() : '?',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: widget.themeColor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.review.name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: widget.poetryColors.textColor,
                      ),
                    ),
                    Text(
                      widget.review.timeAgo,
                      style: TextStyle(
                        fontSize: 11,
                        color: widget.poetryColors.textColor.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  ...List.generate(5, (i) {
                    return Icon(
                      Icons.star_rounded,
                      size: 12,
                      color: i < widget.review.rating ? AppColors.accentOrange : Colors.grey.shade300,
                    );
                  }),
                  if (isOwnReview && !isDeleting) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: deleteReview,
                      child: Icon(
                        Icons.delete_outline_rounded,
                        size: 16,
                        color: Colors.red.shade400,
                      ),
                    ),
                  ],
                  if (isDeleting)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Expandable comment
          if (_isLongComment) ...[
            AnimatedCrossFade(
              firstChild: Text(
                widget.review.comment,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: widget.poetryColors.textColor.withValues(alpha: 0.8),
                ),
              ),
              secondChild: Text(
                widget.review.comment,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: widget.poetryColors.textColor.withValues(alpha: 0.8),
                ),
              ),
              crossFadeState: isCommentExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 300),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => setState(() => isCommentExpanded = !isCommentExpanded),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isCommentExpanded ? 'Sembunyikan' : 'Tampilkan Selengkapnya',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: widget.themeColor,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    isCommentExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    size: 14,
                    color: widget.themeColor,
                  ),
                ],
              ),
            ),
          ] else ...[
            Text(
              widget.review.comment,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: widget.poetryColors.textColor.withValues(alpha: 0.8),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Sheet pengaturan baca khusus Puisi: hanya Tema Warna & Bahasa.
/// Hapus: Jenis Huruf, Ukuran Huruf (dikelola global di Pengaturan & Akun).
/// Tema warna ditampilkan sebagai lingkaran "Aa" konsisten dengan novel reader.
class _PoetryReaderSettingsSheet extends GetView<ReaderController> {
  const _PoetryReaderSettingsSheet();

  @override
  Widget build(BuildContext context) {
    final prefs = Get.find<ReadingPrefsService>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),

          // SEKSI BAHASA (seperti novel reader)
          Text(
            'reader_language_label'.tr,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: AppLanguage.values
                .map((lang) => _LanguageChip(language: lang))
                .toList(),
          ),

          const SizedBox(height: 24),

          // SEKSI TEMA WARNA PUISI (konsisten dengan novel reader: lingkaran "Aa")
          Text(
            'reader_poetry_theme_label'.tr,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 12),
          Obx(
            () => Wrap(
              spacing: 16,
              runSpacing: 12,
              children: app_theme.ReaderTheme.values.map((app_theme.ReaderTheme t) {
                final selected = prefs.poetryTheme.value == t;
                return GestureDetector(
                  onTap: () => prefs.setPoetryTheme(t),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: t.background,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? AppColors.accentOrange
                                : AppColors.border,
                            width: selected ? 2.5 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Aa',
                          style: TextStyle(
                            color: t.textColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (selected)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: AppColors.accentOrange,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// Widget pendukung pilihan bahasa. Memakai LocaleService yang sama dengan
// halaman Pengaturan supaya pilihan bahasa konsisten & tersimpan.
class _LanguageChip extends StatelessWidget {
  final AppLanguage language;

  const _LanguageChip({
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final localeService = Get.find<LocaleService>();

    return Obx(() {
      final selected = localeService.currentLanguage.value == language;

      return GestureDetector(
        onTap: () => localeService.changeLanguage(language),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentBlue : AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.accentBlue : AppColors.border,
            ),
          ),
          child: Text(
            language.displayName,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      );
    });
  }
}