import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' as image_picker;
import 'package:karyaku_app/app/modules/kelola_karya/controllers/kelola_karya_controller.dart';

import '../../../data/models/work_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/book_service.dart';

/// Controller untuk halaman Tambah/Edit Puisi (tanpa sistem bab).
/// Penulis langsung menulis isi puisi dan publikasikan/draft.
class TambahPuisiController extends GetxController {
  final formKey = GlobalKey<FormState>();
  // Form Controllers
  final judulController = TextEditingController();
  final sinopsisController = TextEditingController();
  final isiPuisiController = TextEditingController();
  final tagInputController = TextEditingController();

  // Tags
  final tags = <String>[].obs;

  // Cover
  final coverImageLabel = ''.obs;
  final _coverImagePath = Rx<String?>(null);
  image_picker.XFile? _coverFile;

  String? get coverImagePath => _coverImagePath.value;
  image_picker.XFile? get coverFile => _coverFile;
  set coverFile(image_picker.XFile? file) => _coverFile = file;

  void clearCover() {
    _coverImagePath.value = null;
    _coverFile = null;
    coverImageLabel.value = '';
  }

  // Editing state
  WorkModel? _editingWork;
  WorkModel? get editingWork => _editingWork;
  final isEditing = false.obs;

  // UI State
  final isSavingDraft = false.obs;
  final isPublishing = false.obs;

  final image_picker.ImagePicker _imagePicker = image_picker.ImagePicker();

  @override
  void onInit() {
    super.onInit();
    // Cek argumen dari navigasi (untuk mode edit)
    final args = Get.arguments;
    if (args is WorkModel) {
      _editingWork = args;
      isEditing.value = true;
      _prefillForm(args);
    }
  }

  @override
  void onClose() {
    judulController.dispose();
    sinopsisController.dispose();
    isiPuisiController.dispose();
    tagInputController.dispose();
    super.onClose();
  }

  void _prefillForm(WorkModel work) {
    judulController.text = work.title;
    isiPuisiController.text = work.content;
    if (work.synopsis != null && work.synopsis!.isNotEmpty) {
      sinopsisController.text = work.synopsis!;
    }
    tags.assignAll(work.tags);
  }

  void addTag(String value) {
    final tag = value.trim();
    if (tag.isEmpty) return;
    if (!tags.contains(tag) && tags.length < 5) {
      tags.add(tag);
    }
    tagInputController.clear();
  }

  void removeTag(String tag) {
    tags.remove(tag);
  }

  Future<void> pickCoverImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: image_picker.ImageSource.gallery,
        maxWidth: 600,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (image != null) {
        _coverImagePath.value = image.path;
        _coverFile = image;
        coverImageLabel.value = image.name;
      }
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Gagal memilih gambar: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade400,
      );
    }
  }

  bool _validateForm() {
    if (judulController.text.trim().isEmpty) {
      Get.snackbar(
        'Validasi Gagal',
        'Judul puisi tidak boleh kosong',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade400,
      );
      return false;
    }
    if (isiPuisiController.text.trim().isEmpty) {
      Get.snackbar(
        'Validasi Gagal',
        'Isi puisi tidak boleh kosong',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade400,
      );
      return false;
    }
    return true;
  }

  void _resetForm() {
    judulController.clear();
    sinopsisController.clear();
    isiPuisiController.clear();
    tagInputController.clear();
    tags.clear();
    coverImageLabel.value = '';
    _coverImagePath.value = null;
    _coverFile = null;
    _editingWork = null;
    isEditing.value = false;
  }

  /// Menyimpan puisi ke Supabase. `submit: false` = draft, `true` = pending.
  /// Jika mode edit, mengupdate karya yang sudah ada.
  Future<void> _saveToDatabase({required bool submit}) async {
    if (!AuthService.to.isLoggedIn.value) {
      throw Exception('Silakan masuk terlebih dahulu.');
    }
    final service = Get.find<BookService>();

    String? coverUrl;
    if (_coverFile != null) {
      coverUrl = await service.uploadCover(_coverFile!);
    } else if (_editingWork != null && _editingWork!.cover != null) {
      // Pertahankan cover lama jika tidak diganti
      coverUrl = _editingWork!.cover;
    }

    if (_editingWork != null) {
      await service.updateWork(
        workId: _editingWork!.id,
        title: judulController.text.trim(),
        content: isiPuisiController.text.trim(),
        synopsis: sinopsisController.text.trim().isEmpty ? null : sinopsisController.text.trim(),
        tags: tags.toList(),
        coverUrl: coverUrl,
        submit: submit,
      );
    } else {
      await service.saveWork(
        title: judulController.text.trim(),
        category: 'Puisi',
        content: isiPuisiController.text.trim(),
        synopsis: sinopsisController.text.trim().isEmpty ? null : sinopsisController.text.trim(),
        tags: tags.toList(),
        coverUrl: coverUrl,
        submit: submit,
      );
    }
  }

  /// Refresh data di KelolaKarya lalu kembali ke halaman sebelumnya.
  void _backAndRefresh() {
    try {
      final kelolaCtrl = Get.find<KelolaKaryaController>();
      kelolaCtrl.loadData();
    } catch (_) {
      // KelolaKaryaController mungkin tidak ter-inject (mis. dari profil)
    }
    Get.back();
  }

  Future<void> saveDraft() async {
    if (!_validateForm()) return;

    isSavingDraft.value = true;
    try {
      await _saveToDatabase(submit: false);
      Get.snackbar(
        'Berhasil',
        _editingWork != null ? 'Puisi diperbarui sebagai draft' : 'Puisi disimpan sebagai draft',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade400,
      );

      _resetForm();
      _backAndRefresh();
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Terjadi kesalahan: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade400,
      );
    } finally {
      isSavingDraft.value = false;
    }
  }

  Future<void> publish() async {
    if (!_validateForm()) return;

    final confirmed = await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Publikasikan Puisi?'),
            content: Text(
              'Puisi "${judulController.text}" akan dikirim ke admin untuk '
              'diverifikasi sebelum tampil ke publik.',
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () => Get.back(result: true),
                child: const Text('Kirim', style: TextStyle(color: Colors.blue)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;

    isPublishing.value = true;
    try {
      await _saveToDatabase(submit: true);
      Get.snackbar(
        'Berhasil Dikirim',
        _editingWork != null ? 'Puisi diperbarui & dikirim ulang ke admin' : 'Puisi Anda sedang menunggu persetujuan admin.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade400,
        duration: const Duration(seconds: 3),
      );

      _resetForm();
      _backAndRefresh();
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Terjadi kesalahan saat mengirim: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade400,
      );
    } finally {
      isPublishing.value = false;
    }
  }
}