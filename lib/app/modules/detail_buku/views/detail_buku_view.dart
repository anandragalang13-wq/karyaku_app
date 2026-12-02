import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:karyaku_app/app/services/book_service.dart';

import '../../../data/models/review_model.dart';
import '../../../services/auth_service.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/book_cover.dart';
import '../../../widgets/rating_stars.dart';
import '../controllers/detail_buku_controller.dart';

class DetailBukuView extends GetView<DetailBukuController> {
  const DetailBukuView({super.key});

  @override
  Widget build(BuildContext context) {
    final book = controller.book;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            backgroundColor: AppColors.background,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
              onPressed: Get.back,
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: book.coverGradient,
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Container(color: Colors.black.withOpacity(0.15)),
                  Center(
                    child: BookCoverImage(
                      coverAsset: book.coverAsset,
                      gradient: book.coverGradient,
                      icon: book.coverIcon,
                      width: 130,
                      height: 175,
                      borderRadius: 10,
                      iconSize: 46,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    book.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  RichText(
                    text: TextSpan(
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13),
                      children: [
                        TextSpan(text: 'book_by'.tr),
                        TextSpan(
                          text: book.author,
                          style: const TextStyle(
                            color: AppColors.accentBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Follow button + followers count
                  Obx(() {
                    final isLoggedIn = AuthService.to.isLoggedIn.value;
                    if (book.authorId.isEmpty || !isLoggedIn) {
                      return const SizedBox.shrink();
                    }
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${controller.followersCount.value} ${'followers_count'.tr}',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 12),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: controller.toggleFollow,
                          icon: Icon(
                            controller.isFollowing.value
                                ? Icons.check_circle_outline_rounded
                                : Icons.person_add_rounded,
                            size: 16,
                          ),
                          label: Text(
                            controller.isFollowing.value
                                ? 'following_button'.tr
                                : 'follow_button'.tr,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: controller.isFollowing.value
                                ? AppColors.success
                                : AppColors.accentBlue,
                            side: BorderSide(
                              color: controller.isFollowing.value
                                  ? AppColors.success
                                  : AppColors.accentBlue,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    );
                  }),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RatingStars(rating: book.rating, size: 15),
                      _dot(),
                      Icon(Icons.remove_red_eye_outlined,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(_formatViews(book.views),
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 13)),
                      _dot(),
                      Icon(Icons.menu_book_outlined,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text('${book.totalChapters} ${'book_chapters_suffix'.tr}',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.center,
                    children: book.tags
                        .map(
                          (t) => Chip(
                            label:
                                Text(t, style: const TextStyle(fontSize: 12)),
                            backgroundColor: t.toLowerCase().contains('cerpen')
                                ? AppColors.accentBlue.withOpacity(0.12)
                                : AppColors.border.withOpacity(0.6),
                            labelStyle: TextStyle(
                              color: t.toLowerCase().contains('cerpen')
                                  ? AppColors.accentBlue
                                  : AppColors.textSecondary,
                            ),
                            side: BorderSide.none,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('book_synopsis'.tr,
                      style:
                          const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Obx(
                    () => Text(
                      book.synopsis,
                      maxLines: controller.isSynopsisExpanded.value ? null : 3,
                      overflow: controller.isSynopsisExpanded.value
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          height: 1.5),
                    ),
                  ),
                  GestureDetector(
                    onTap: controller.toggleSynopsis,
                    child: Obx(
                      () => Text(
                        controller.isSynopsisExpanded.value
                            ? 'book_show_less'.tr
                            : 'book_show_more'.tr,
                        style: const TextStyle(
                          color: AppColors.accentBlue,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.only(top: 20),
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('book_reviews'.tr,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      Text('see_all'.tr,
                          style: const TextStyle(
                              color: AppColors.accentBlue,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(book.rating.toStringAsFixed(1),
                          style: const TextStyle(
                              fontSize: 32, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FullRatingStars(rating: book.rating, size: 18),
                          Text('book_out_of_5'.tr,
                              style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12)),
                        ],
                      ),
                      const Spacer(),
                      OutlinedButton(
                        onPressed: () => _showWriteReviewSheet(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryNavy,
                          side: BorderSide(color: AppColors.primaryNavy),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text('book_write_review'.tr),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Obx(
                    () => Column(
                      children: controller.reviews
                          .map((r) => _ReviewTile(
                                review: r,
                                bookId: book.id,
                                onReviewDeleted: () => controller.loadReviews(),
                              ))
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Obx(
                () => _RoundIconButton(
                  icon: controller.isBookmarked.value
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  onTap: controller.toggleBookmark,
                ),
              ),
              const SizedBox(width: 10),
              // Bagikan detail karya ke aplikasi lain (dialog share sistem).
              _RoundIconButton(
                icon: Icons.share_outlined,
                onTap: controller.shareBook,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: controller.startReading,
                  icon: const Icon(Icons.menu_book_rounded, size: 18),
                  label: Text('book_start_reading'.tr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text('•', style: TextStyle(color: AppColors.textMuted)),
      );

  /// Alur ulasan:
  /// - Sudah login  → form ulasan langsung terbuka, bisa langsung dikirim.
  /// - Belum login  → form TIDAK dibuka, langsung diarahkan ke halaman
  ///   masuk (lihat [DetailBukuController.promptLoginToReview]) supaya
  ///   pengguna tidak perlu mengisi ulasan dulu baru gagal saat dikirim.
  void _showWriteReviewSheet(BuildContext context) {
    if (!controller.isLoggedIn) {
      controller.promptLoginToReview();
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WriteReviewSheet(controller: controller),
    );
  }

  String _formatViews(int v) {
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}k';
    return '$v';
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primaryNavy),
      ),
    );
  }
}

class _WriteReviewSheet extends StatefulWidget {
  final DetailBukuController controller;
  const _WriteReviewSheet({required this.controller});

  @override
  State<_WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends State<_WriteReviewSheet> {
  int _rating = 5;
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submit() {
    final success = widget.controller.submitReview(
      rating: _rating,
      comment: _commentController.text,
    );
    if (success) {
      Navigator.of(context).pop();
      Get.snackbar(
        'book_review_sent_title'.tr,
        'book_review_sent_message'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('book_write_review'.tr,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (i) {
                  final starValue = i + 1;
                  return IconButton(
                    onPressed: () => setState(() => _rating = starValue),
                    icon: Icon(
                      starValue <= _rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: AppColors.star,
                      size: 32,
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _commentController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'book_review_hint'.tr,
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text('book_send_review'.tr,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewTile extends StatefulWidget {
  final ReviewModel review;
  final String bookId;
  final VoidCallback? onReviewDeleted;

  const _ReviewTile({
    required this.review,
    required this.bookId,
    this.onReviewDeleted,
  });

  @override
  State<_ReviewTile> createState() => _ReviewTileState();
}

class _ReviewTileState extends State<_ReviewTile> {
  final BookService _bookService = Get.find<BookService>();
  bool _isDeleting = false;
  bool _isOwnReview = false;

  @override
  void initState() {
    super.initState();
    _checkIfOwnReview();
  }

  Future<void> _checkIfOwnReview() async {
    final authService = Get.find<AuthService>();
    final user = authService.currentUser.value;
    if (user != null && widget.review.userId == user.id) {
      setState(() => _isOwnReview = true);
    }
  }

  Future<void> _deleteReview() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Hapus Ulasan'),
        content: const Text('Apakah Anda yakin ingin menghapus ulasan ini?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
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

    setState(() => _isDeleting = true);
    final ok = await _bookService.deleteReview(bookId: widget.bookId);
    if (ok) {
      Get.snackbar('Berhasil', 'Ulasan dihapus');
      widget.onReviewDeleted?.call();
    } else {
      Get.snackbar('Gagal', 'Gagal menghapus ulasan');
    }
    setState(() => _isDeleting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: widget.review.avatarColor,
            child: Text(
              widget.review.name.substring(0, 1),
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(widget.review.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13)),
                    const Spacer(),
                    Text(widget.review.timeAgo,
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 11)),
                    if (_isOwnReview && !_isDeleting) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _deleteReview,
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: Colors.red.shade400,
                        ),
                      ),
                    ],
                    if (_isDeleting)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                FullRatingStars(rating: widget.review.rating.toDouble(), size: 13),
                const SizedBox(height: 6),
                Text(widget.review.comment,
                    style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}