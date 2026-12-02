import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/work_model.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/poetry_card.dart';
import '../controllers/beranda_controller.dart';

// ============================================================
// COVER BUKU — bisa dari asset lokal (assets/images/...) atau
// URL jaringan, tergantung isi field `cover` di WorkModel.
// ============================================================

Widget buildWorkCover(
  WorkModel work, {
  required double width,
  required double height,
}) {
  final cover = work.cover;

  if (cover == null || cover.isEmpty) {
    return _CoverPlaceholder(work: work, width: width, height: height);
  }

  final isLocalAsset = cover.startsWith('assets/');

  final Widget image = isLocalAsset
      ? Image.asset(
          cover,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _CoverPlaceholder(work: work, width: width, height: height);
          },
        )
      : Image.network(
          cover,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _CoverPlaceholder(work: work, width: width, height: height);
          },
        );

  return image;
}

class BerandaView extends GetView<BerandaController> {
  const BerandaView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _BerandaBody(
          controller: controller,
        ),
      ),
    );
  }
}

class _BerandaBody extends StatefulWidget {
  final BerandaController controller;

  const _BerandaBody({
    required this.controller,
  });

  @override
  State<_BerandaBody> createState() => _BerandaBodyState();
}

// Sentinel key internal (bukan teks tampilan) untuk chip genre "Untuk Anda".
const String _kForYouKey = '__for_you__';

// Label yang ditampilkan untuk sebuah genre (menerjemahkan sentinel).
String _genreLabel(String genre) {
  return genre == _kForYouKey ? 'home_for_you'.tr : genre;
}

class _BerandaBodyState extends State<_BerandaBody> {
  int _selectedGenreIndex = 0;

  // Pencarian langsung (live search) di halaman Beranda.
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final RxList<WorkModel> _searchResults = <WorkModel>[].obs;
  final RxBool _showSearchResults = false.obs;
  final RxBool _isSearching = false.obs;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onSearchFocusChanged);
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchFocusNode
      ..removeListener(_onSearchFocusChanged)
      ..dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchFocusChanged() => setState(() {});

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      _showSearchResults.value = false;
      _searchResults.clear();
      return;
    }
    _isSearching.value = true;
    // Filter dari allWorks yang sudah dimuat
    final allWorks = widget.controller.allWorks;
    final results = allWorks
        .where((work) {
          final title = work.title.toLowerCase();
          final author = work.authorName?.toLowerCase() ?? '';
          final tags = work.tags.map((t) => t.toLowerCase()).join(' ');
          return title.contains(query) ||
              author.contains(query) ||
              tags.contains(query);
        })
        .take(10)
        .toList();
    _searchResults.assignAll(results);
    _showSearchResults.value = true;
    _isSearching.value = false;
  }

  /// Membersihkan kata kunci & menutup hasil pencarian.
  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
    _searchResults.clear();
    _showSearchResults.value = false;
    setState(() {});
  }

  /// Mengetuk salah satu hasil pencarian → buka detail karya langsung.
  void _openResult(WorkModel work) {
    _clearSearch();
    widget.controller.openWorkDetail(work);
  }

  // ============================================================
  // MEMBUAT DAFTAR GENRE
  // ============================================================

  List<String> _buildGenres(List<WorkModel> works) {
    final freq = <String, int>{};

    for (final work in works) {
      for (final tag in work.tags) {
        freq[tag] = (freq[tag] ?? 0) + 1;
      }
    }

    final sortedTags = freq.keys.toList()
      ..sort(
        (a, b) => freq[b]!.compareTo(freq[a]!),
      );

    return [
      _kForYouKey,
      ...sortedTags.take(4),
    ];
  }

  // ============================================================
  // PILIHAN TERBAIK
  // ============================================================

  List<WorkModel> _forYouWorks(
    List<WorkModel> allWorks,
    String genre,
  ) {
    if (genre == _kForYouKey) {
      return allWorks.take(6).toList();
    }

    final filtered = allWorks
        .where(
          (work) => work.tags.contains(genre),
        )
        .take(6)
        .toList();

    // Fallback: jika genre dipilih tapi tidak ada karya dengan tag tsb,
    // tampilkan 6 karya pertama sebagai fallback
    if (filtered.isEmpty) {
      return allWorks.take(6).toList();
    }
    return filtered;
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    // PENTING: pakai Obx (bukan GetBuilder) karena state controller
    // berupa variabel reaktif (.obs). GetBuilder hanya rebuild kalau
    // controller memanggil update(), sehingga spinner tidak pernah hilang.
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      if (controller.errorMessage.isNotEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 48, color: AppColors.danger),
                const SizedBox(height: 12),
                Text(
                  controller.errorMessage.value,
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                  onPressed: controller.loadBerandaData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryNavy,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        );
      }

      // toList() = salinan, sekaligus memastikan Obx membaca list reaktif.
      final allWorks = controller.allWorks.toList();

      // ========================================================
      // GENRE
      // ========================================================

      final genres = _buildGenres(allWorks);

      final safeGenreIndex = genres.isEmpty
          ? 0
          : (_selectedGenreIndex < genres.length ? _selectedGenreIndex : 0);

      // ========================================================
      // PILIHAN TERBAIK
      // ========================================================

      final forYouWorks = genres.isEmpty
          ? <WorkModel>[]
          : _forYouWorks(
              allWorks,
              genres[safeGenreIndex],
            );

      // ========================================================
      // PALING POPULER
      // ========================================================
      //
      // Menggunakan karya yang sama dari database.
      // Tidak memakai sublist(4), supaya tidak kosong.
      //
      final popularWorks = allWorks.take(10).toList();

      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==================================================
            // HEADER
            // ==================================================

            _TopHeader(
              controller: controller,
              searchController: _searchController,
              searchFocusNode: _searchFocusNode,
              searchResults: _searchResults,
              showSearchResults: _showSearchResults,
              isSearching: _isSearching,
              onClearSearch: _clearSearch,
              onOpenResult: _openResult,
            ),

            const SizedBox(height: 22),

            // ==================================================
            // PILIHAN TERBAIK
            // ==================================================

            _SectionHeader(
              title: 'home_best_picks'.tr,
            ),

            const SizedBox(height: 12),

            // GENRE
            if (genres.isNotEmpty)
              _GenreChips(
                genres: genres,
                selectedIndex: safeGenreIndex,
                onSelected: (index) {
                  setState(() {
                    _selectedGenreIndex = index;
                  });
                },
              ),

            const SizedBox(height: 16),

            // KARYA PILIHAN
            _WorkHorizontalList(
              works: forYouWorks,
              onTap: controller.openWorkDetail,
            ),

            const SizedBox(height: 30),

            // ==================================================
            // PALING POPULER
            // ==================================================

            _SectionHeader(
              title: 'home_most_popular'.tr,
            ),

            const SizedBox(height: 16),

            // GRID PERINGKAT 2 KOLOM
            _PopularWorkGrid(
              works: popularWorks,
              onTap: controller.openWorkDetail,
            ),

            const SizedBox(height: 30),

            // ==================================================
            // SEMUA KARYA
            // ==================================================

            _SectionHeader(
              title: 'home_all_works'.tr,
            ),

            const SizedBox(height: 16),

            // GRID SEMUA KARYA 2 KOLOM
            _AllWorksGrid(
              works: allWorks,
              onTap: controller.openWorkDetail,
            ),

            const SizedBox(height: 30),
          ],
        ),
      );
    });
  }
}

// ============================================================
// HEADER
// ============================================================

class _TopHeader extends StatefulWidget {
  final BerandaController controller;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final RxList<WorkModel> searchResults;
  final RxBool showSearchResults;
  final RxBool isSearching;
  final VoidCallback onClearSearch;
  final Function(WorkModel) onOpenResult;

  const _TopHeader({
    required this.controller,
    required this.searchController,
    required this.searchFocusNode,
    required this.searchResults,
    required this.showSearchResults,
    required this.isSearching,
    required this.onClearSearch,
    required this.onOpenResult,
  });

  @override
  State<_TopHeader> createState() => _TopHeaderState();
}

class _TopHeaderState extends State<_TopHeader> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20,
        8,
        20,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // LOGO KARYAKU
              Image.asset(
                'assets/images/logo.png',
                width: 40,
                height: 40,
                fit: BoxFit.contain,
                errorBuilder: (
                  context,
                  error,
                  stackTrace,
                ) {
                  return Icon(
                    Icons.auto_stories,
                    size: 40,
                    color: AppColors.accentBlue,
                  );
                },
              ),

              const SizedBox(width: 10),

              // NAMA APLIKASI
              Text(
                'KARYAKU',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: AppColors.textPrimary,
                ),
              ),

              const Spacer(),
            ],
          ),

          // KOLOM PENCARIAN LANGSUNG DI BERANDA (Tema Navy konsisten)
          TextField(
            controller: widget.searchController,
            focusNode: widget.searchFocusNode,
            textInputAction: TextInputAction.search,
            style: const TextStyle(color: AppColors.textPrimary),
            onSubmitted: (value) {
              if (widget.searchResults.isNotEmpty) {
                widget.onOpenResult(widget.searchResults.first);
              }
            },
            decoration: InputDecoration(
              hintText: 'search_hint'.tr,
              hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded,
                  color: AppColors.textSecondary, size: 20),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: widget.searchController,
                builder: (context, value, _) {
                  if (value.text.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Obx(() {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.isSearching.value)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: AppColors.primaryNavy),
                            ),
                          )
                        else
                          IconButton(
                            icon: Icon(Icons.clear_rounded,
                                color: AppColors.textSecondary, size: 20),
                            onPressed: widget.onClearSearch,
                          ),
                      ],
                    );
                  });
                },
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide:
                    const BorderSide(color: AppColors.accentBlue, width: 1.5),
              ),
            ),
          ),

          // HASIL PENCARIAN (Dropdown)
          Obx(() {
            if (!widget.showSearchResults.value ||
                widget.searchResults.isEmpty) {
              return const SizedBox.shrink();
            }
            return Container(
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.searchResults.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: AppColors.border),
                itemBuilder: (context, index) {
                  final work = widget.searchResults[index];
                  // Khusus Puisi: gunakan layout tipografi
                  if (work.type == WorkType.puisi) {
                    return _PoetrySearchTile(
                        work: work, onTap: () => widget.onOpenResult(work));
                  }
                  return ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: buildWorkCover(work, width: 40, height: 53),
                    ),
                    title: Text(
                      work.title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      work.authorName ?? '',
                      style: TextStyle(
                          fontSize: 11, color: AppColors.textSecondary),
                    ),
                    onTap: () => widget.onOpenResult(work),
                  );
                },
              ),
            );
          }),

          const SizedBox(height: 16),

          // GARIS BIRU
          Container(
            height: 3,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.accentBlue,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SECTION HEADER
// ============================================================

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

// ============================================================
// GENRE CHIPS
// ============================================================

class _GenreChips extends StatelessWidget {
  final List<String> genres;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _GenreChips({
    required this.genres,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: genres.length,
        itemBuilder: (context, index) {
          final selected = index == selectedIndex;

          return Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 20 : 8,
              right: index == genres.length - 1 ? 20 : 0,
            ),
            child: GestureDetector(
              onTap: () => onSelected(index),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.accentBlue.withOpacity(0.15)
                      : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(20),
                  border: selected
                      ? Border.all(
                          color: AppColors.accentBlue,
                          width: 1.5,
                        )
                      : null,
                ),
                child: Text(
                  _genreLabel(genres[index]),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color:
                        selected ? AppColors.accentBlue : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// LIST KARYA HORIZONTAL
// ============================================================

class _WorkHorizontalList extends StatelessWidget {
  final List<WorkModel> works;
  final ValueChanged<WorkModel> onTap;

  const _WorkHorizontalList({
    required this.works,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (works.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
        ),
        child: Container(
          height: 150,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              'home_no_works'.tr,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: works.length,
        itemBuilder: (context, index) {
          final work = works[index];

          return Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 20 : 12,
              right: index == works.length - 1 ? 20 : 0,
            ),
            child: GestureDetector(
              onTap: () => onTap(work),
              child: work.type == WorkType.puisi
                  ? PoetryCardHorizontal(work: work, onTap: () => onTap(work))
                  : SizedBox(
                      width: 112,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: buildWorkCover(
                              work,
                              width: 112,
                              height: 150,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            work.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            work.tags.isNotEmpty
                                ? work.tags.first
                                : work.authorId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Rating real dari database
                          Row(
                            children: [
                              Icon(Icons.star_rounded, size: 12, color: AppColors.accentOrange),
                              const SizedBox(width: 2),
                              Text(
                                work.rating.toStringAsFixed(1),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accentOrange,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// PLACEHOLDER COVER
// ============================================================

class _CoverPlaceholder extends StatelessWidget {
  final WorkModel work;
  final double width;
  final double height;

  const _CoverPlaceholder({
    required this.work,
    this.width = 112,
    this.height = 150,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        work.type == WorkType.puisi ? Icons.edit_note : Icons.auto_stories,
        size: width * 0.32,
        color: Colors.grey.shade600,
      ),
    );
  }
}

// ============================================================
// GRID "PALING POPULER" — 2 KOLOM DENGAN BADGE PERINGKAT
// ============================================================

class _PopularWorkGrid extends StatelessWidget {
  final List<WorkModel> works;
  final ValueChanged<WorkModel> onTap;

  const _PopularWorkGrid({
    required this.works,
    required this.onTap,
  });

  // Warna badge peringkat, diulang bergantian seperti pada referensi.
  static const List<Color> _rankColors = [
    AppColors.accentOrange,
    AppColors.primaryNavy,
    AppColors.accentGreen,
    AppColors.accentPurple,
    AppColors.textMuted,
    AppColors.danger,
  ];

  @override
  Widget build(BuildContext context) {
    if (works.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          height: 100,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              'home_no_works'.tr,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ),
        ),
      );
    }

    // Susun jadi baris berisi 2 karya (kiri & kanan) seperti referensi.
    final rows = <Widget>[];
    for (var i = 0; i < works.length; i += 2) {
      final left = works[i];
      final leftTile = _PopularWorkTile(
        rank: i + 1,
        work: left,
        color: _rankColors[i % _rankColors.length],
        onTap: () => onTap(left),
      );

      Widget rightTile = const SizedBox.shrink();
      if (i + 1 < works.length) {
        final right = works[i + 1];
        rightTile = _PopularWorkTile(
          rank: i + 2,
          work: right,
          color: _rankColors[(i + 1) % _rankColors.length],
          onTap: () => onTap(right),
        );
      }

      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: leftTile),
              const SizedBox(width: 16),
              Expanded(child: rightTile),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: rows),
    );
  }
}

// ============================================================
// GRID "SEMUA KARYA" — 2 KOLOM TANPA BADGE PERINGKAT
// ============================================================

class _AllWorksGrid extends StatelessWidget {
  final List<WorkModel> works;
  final ValueChanged<WorkModel> onTap;

  const _AllWorksGrid({
    required this.works,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (works.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          height: 100,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              'home_no_works'.tr,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ),
        ),
      );
    }

    // Susun jadi baris berisi 2 karya (kiri & kanan).
    final rows = <Widget>[];
    for (var i = 0; i < works.length; i += 2) {
      final left = works[i];
      final leftTile = _AllWorkTile(
        work: left,
        onTap: () => onTap(left),
      );

      Widget rightTile = const SizedBox.shrink();
      if (i + 1 < works.length) {
        final right = works[i + 1];
        rightTile = _AllWorkTile(
          work: right,
          onTap: () => onTap(right),
        );
      }

      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: leftTile),
              const SizedBox(width: 16),
              Expanded(child: rightTile),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: rows),
    );
  }
}

class _AllWorkTile extends StatelessWidget {
  final WorkModel work;
  final VoidCallback onTap;

  const _AllWorkTile({
    required this.work,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Khusus Puisi: gunakan layout tipografi tanpa cover
    if (work.type == WorkType.puisi) {
      return _PoetryAllWorkTile(work: work, onTap: onTap);
    }

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: buildWorkCover(work, width: double.infinity, height: 120),
          ),
          const SizedBox(height: 6),
          Text(
            work.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              if (work.tags.isNotEmpty) ...[
                Text(
                  work.tags.first,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              // Rating real dari database
              Icon(Icons.star_rounded, size: 12, color: AppColors.accentOrange),
              const SizedBox(width: 2),
              Text(
                work.rating.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentOrange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PoetryAllWorkTile extends StatelessWidget {
  final WorkModel work;
  final VoidCallback onTap;

  const _PoetryAllWorkTile({
    required this.work,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final firstVerse = _extractFirstVerse(work.content);
    final themeColor = _getThemeColor(work.tags);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              themeColor.withValues(alpha: 0.12),
              themeColor.withValues(alpha: 0.04),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: themeColor.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: themeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Puisi',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: themeColor,
                    ),
                  ),
                ),
                const Spacer(),
                // Rating real dari database
                Icon(Icons.star_rounded, size: 12, color: AppColors.accentOrange),
                const SizedBox(width: 2),
                Text(
                  work.rating.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentOrange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              work.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.25,
              ),
            ),
            if (firstVerse.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '"$firstVerse"',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: AppColors.textSecondary.withValues(alpha: 0.8),
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _extractFirstVerse(String content) {
    final lines = content
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) return '';
    final firstLines = lines.take(2).join(' / ');
    return firstLines.length > 60
        ? '${firstLines.substring(0, 57)}...'
        : firstLines;
  }

  Color _getThemeColor(List<String> tags) {
    if (tags.isEmpty) return AppColors.badgePuisi;
    final tag = tags.first.toLowerCase();
    if (tag.contains('cinta') ||
        tag.contains('romantis') ||
        tag.contains('love')) {
      return const Color(0xFFE91E63);
    }
    if (tag.contains('malam') ||
        tag.contains('gelap') ||
        tag.contains('night')) {
      return const Color(0xFF673AB7);
    }
    if (tag.contains('alam') ||
        tag.contains('nature') ||
        tag.contains('hijau')) {
      return const Color(0xFF4CAF50);
    }
    if (tag.contains('sedih') ||
        tag.contains('galau') ||
        tag.contains('duka')) {
      return const Color(0xFF2196F3);
    }
    if (tag.contains('harapan') ||
        tag.contains('semangat') ||
        tag.contains('motivasi')) {
      return const Color(0xFFFF9800);
    }
    return AppColors.badgePuisi;
  }
}

class _PopularWorkTile extends StatelessWidget {
  final int rank;
  final WorkModel work;
  final Color color;
  final VoidCallback onTap;

  const _PopularWorkTile({
    required this.rank,
    required this.work,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Khusus Puisi: gunakan layout tipografi tanpa cover
    if (work.type == WorkType.puisi) {
      return _PoetryPopularTile(
          rank: rank, work: work, color: color, onTap: onTap);
    }

    return GestureDetector(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: buildWorkCover(work, width: 64, height: 86),
              ),
              Positioned(
                left: 0,
                top: 0,
                child: Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(8),
                      bottomRight: Radius.circular(8),
                    ),
                  ),
                  child: Text(
                    '$rank',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  work.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  work.tags.isNotEmpty ? work.tags.first : work.authorId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                // Rating real dari database
                Row(
                  children: [
                    Icon(Icons.star_rounded, size: 12, color: AppColors.accentOrange),
                    const SizedBox(width: 2),
                    Text(
                      work.rating.toStringAsFixed(1),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentOrange,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PoetryPopularTile extends StatelessWidget {
  final int rank;
  final WorkModel work;
  final Color color;
  final VoidCallback onTap;

  const _PoetryPopularTile({
    required this.rank,
    required this.work,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final firstVerse = _extractFirstVerse(work.content);
    final themeColor = _getThemeColor(work.tags);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              themeColor.withValues(alpha: 0.12),
              themeColor.withValues(alpha: 0.04),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: themeColor.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Badge ranking
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  bottomRight: Radius.circular(8),
                ),
              ),
              child: Text(
                '$rank',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Konten puisi
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: themeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Puisi',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: themeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    work.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.25,
                    ),
                  ),
                  if (firstVerse.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '"$firstVerse"',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textSecondary.withValues(alpha: 0.8),
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _extractFirstVerse(String content) {
    final lines = content
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) return '';
    final firstLines = lines.take(2).join(' / ');
    return firstLines.length > 60
        ? '${firstLines.substring(0, 57)}...'
        : firstLines;
  }

  Color _getThemeColor(List<String> tags) {
    if (tags.isEmpty) return AppColors.badgePuisi;
    final tag = tags.first.toLowerCase();
    if (tag.contains('cinta') ||
        tag.contains('romantis') ||
        tag.contains('love')) {
      return const Color(0xFFE91E63);
    }
    if (tag.contains('malam') ||
        tag.contains('gelap') ||
        tag.contains('night')) {
      return const Color(0xFF673AB7);
    }
    if (tag.contains('alam') ||
        tag.contains('nature') ||
        tag.contains('hijau')) {
      return const Color(0xFF4CAF50);
    }
    if (tag.contains('sedih') ||
        tag.contains('galau') ||
        tag.contains('duka')) {
      return const Color(0xFF2196F3);
    }
    if (tag.contains('harapan') ||
        tag.contains('semangat') ||
        tag.contains('motivasi')) {
      return const Color(0xFFFF9800);
    }
    return AppColors.badgePuisi;
  }
}

/// Tile pencarian khusus untuk Puisi
class _PoetrySearchTile extends StatelessWidget {
  final WorkModel work;
  final VoidCallback onTap;

  const _PoetrySearchTile({
    required this.work,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final firstVerse = _extractFirstVerse(work.content);
    final themeColor = _getThemeColor(work.tags);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        width: 40,
        height: 53,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: LinearGradient(
            colors: [
              themeColor.withValues(alpha: 0.15),
              themeColor.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: themeColor.withValues(alpha: 0.3)),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 3,
                decoration: BoxDecoration(
                  color: themeColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(6),
                    bottomLeft: Radius.circular(6),
                  ),
                ),
              ),
            ),
            Center(
              child: Icon(
                Icons.format_quote_rounded,
                color: themeColor.withValues(alpha: 0.6),
                size: 20,
              ),
            ),
          ],
        ),
      ),
      title: Text(
        work.title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (firstVerse.isNotEmpty) ...[
            Text(
              '"$firstVerse"',
              style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: AppColors.textSecondary.withValues(alpha: 0.7),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (work.authorName != null)
            Text(
              work.authorName!,
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
        ],
      ),
      onTap: onTap,
    );
  }

  String _extractFirstVerse(String content) {
    final lines = content
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) return '';
    final firstLine = lines.first;
    return firstLine.length > 40
        ? '${firstLine.substring(0, 37)}...'
        : firstLine;
  }

  Color _getThemeColor(List<String> tags) {
    if (tags.isEmpty) return AppColors.badgePuisi;
    final tag = tags.first.toLowerCase();
    if (tag.contains('cinta') ||
        tag.contains('romantis') ||
        tag.contains('love')) {
      return const Color(0xFFE91E63);
    }
    if (tag.contains('malam') ||
        tag.contains('gelap') ||
        tag.contains('night')) {
      return const Color(0xFF673AB7);
    }
    if (tag.contains('alam') ||
        tag.contains('nature') ||
        tag.contains('hijau')) {
      return const Color(0xFF4CAF50);
    }
    if (tag.contains('sedih') ||
        tag.contains('galau') ||
        tag.contains('duka')) {
      return const Color(0xFF2196F3);
    }
    if (tag.contains('harapan') ||
        tag.contains('semangat') ||
        tag.contains('motivasi')) {
      return const Color(0xFFFF9800);
    }
    return AppColors.badgePuisi;
  }
}
