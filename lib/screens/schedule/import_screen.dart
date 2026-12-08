import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/schedule_parser.dart';
import '../../services/ocr_service.dart';
import '../widgets/app_button.dart';
import '../widgets/dashboard_widgets.dart';

/// Memilih foto KRS / jadwal dosen, lalu membacanya dengan OCR.
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  final _picker = ImagePicker();
  final _ocr = OcrService();
  String? _path;
  bool _busy = false;

  @override
  void dispose() {
    _ocr.dispose();
    super.dispose();
  }

  void _msg(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pick(ImageSource source) async {
    try {
      final x = await _picker.pickImage(
        source: source,
        imageQuality: 95,
        maxWidth: 2600, // cukup tajam untuk OCR, tidak membebani memori
        maxHeight: 2600,
      );
      if (x != null) setState(() => _path = x.path);
    } catch (e) {
      _msg('Tidak dapat mengambil gambar: $e');
    }
  }

  Future<void> _scan() async {
    final path = _path;
    if (path == null || _busy) return;
    if (!OcrService.isSupported) {
      _msg('Pindai foto hanya tersedia di Android/iOS. Gunakan "Tempel teks jadwal".');
      return;
    }
    setState(() => _busy = true);
    try {
      final out = await _ocr.read(path);
      if (!mounted) return;
      if (out.isEmpty) {
        _msg('Tidak ada teks yang terdeteksi. Coba foto yang lebih terang dan lurus.');
        return;
      }
      // Coba dua cara membaca (baris tabel digabung / baris asli), pakai yang terbaik.
      final drafts = ScheduleParser.best([
        ScheduleParser.parse(out.rows),
        ScheduleParser.parse(out.lines),
      ]);
      if (drafts.isEmpty) {
        _msg('Teks terbaca, tetapi jadwal tidak dikenali. Coba "Tempel teks jadwal" '
            'atau isi manual.');
      } else {
        context.push('/schedule/import/review', extra: ImportResult(path, drafts));
      }
    } on UnsupportedError catch (e) {
      if (mounted) _msg('${e.message}');
    } catch (e) {
      if (mounted) _msg('Gagal memindai foto: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Cadangan bila OCR tidak tersedia / gagal: tempel teks jadwal lalu urai.
  Future<void> _pasteText() async {
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tempel teks jadwal'),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: ctrl,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: 'Senin\n08.00-10.30 Pemrograman Mobile R.201\n'
                  'Selasa 13.00-15.00 Jaringan Komputer Lab 2',
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Urai')),
        ],
      ),
    );
    // Controller tidak di-dispose di sini: animasi tutup dialog masih memakainya.
    if (text == null || text.trim().isEmpty || !mounted) return;
    final drafts = ScheduleParser.parse(text.split(RegExp(r'[\r\n]+')));
    if (drafts.isEmpty) {
      _msg('Jadwal tidak dikenali. Pastikan ada hari, jam, dan nama mata kuliah.');
      return;
    }
    context.push('/schedule/import/review', extra: ImportResult('', drafts));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (kIsWeb) {
      return Scaffold(
        body: Column(
          children: [
            WavePageHeader(
              title: 'Impor Jadwal',
              subtitle: 'Foto KRS atau jadwal kuliah',
              onBack: () => context.pop(),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Impor jadwal dari foto (kamera + OCR) hanya tersedia di Android/iOS.\n'
                        'Di browser, tempel teks jadwal atau tambahkan secara manual lewat tombol +.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      AppButton(
                          label: 'Tempel teks jadwal',
                          icon: Icons.paste,
                          onPressed: _pasteText),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: Column(
        children: [
          WavePageHeader(
            title: 'Impor Jadwal',
            subtitle: 'Pindai foto KRS atau tempel teks jadwal',
            onBack: () => context.pop(),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Text('Foto KRS atau jadwal dari dosen',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Aplikasi membaca teks pada foto secara otomatis',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.hintColor, fontSize: 12)),
                  const SizedBox(height: 16),
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Container(
                      decoration: softCardDecoration(context, radius: 16).copyWith(
                        border: Border.all(color: AppTheme.primary, width: 1.5),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _path == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.photo_camera_outlined,
                                    size: 56, color: AppTheme.primary),
                                const SizedBox(height: 8),
                                const Text('Belum ada foto',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.primary)),
                                Text('Ambil foto atau pilih dari galeri',
                                    style:
                                        TextStyle(color: theme.hintColor, fontSize: 12)),
                              ],
                            )
                          : Image.file(File(_path!), fit: BoxFit.contain),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Ambil Foto',
                    icon: Icons.photo_camera,
                    onPressed: () => _pick(ImageSource.camera),
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Pilih dari Galeri',
                    icon: Icons.photo_library_outlined,
                    outlined: true,
                    onPressed: () => _pick(ImageSource.gallery),
                  ),
                  if (_path != null) ...[
                    const SizedBox(height: 10),
                    AppButton(
                      label: 'Pindai Jadwal',
                      icon: Icons.document_scanner,
                      loading: _busy,
                      onPressed: _scan,
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: _busy ? null : _pasteText,
                    icon: const Icon(Icons.paste, size: 18),
                    label: const Text('Tempel teks jadwal'),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF9C3),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFDE047)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tips agar hasil akurat',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF854D0E))),
                        SizedBox(height: 6),
                        Text('•  Foto dalam cahaya terang',
                            style: TextStyle(color: Color(0xFF854D0E), fontSize: 12)),
                        Text('•  Posisi lurus, tidak miring',
                            style: TextStyle(color: Color(0xFF854D0E), fontSize: 12)),
                        Text('•  Seluruh tabel masuk dalam foto',
                            style: TextStyle(color: Color(0xFF854D0E), fontSize: 12)),
                        Text('•  Periksa hasilnya di layar berikutnya sebelum disimpan',
                            style: TextStyle(color: Color(0xFF854D0E), fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
