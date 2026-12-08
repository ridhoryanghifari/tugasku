import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku/screens/widgets/app_button.dart';
import 'package:tugasku/screens/widgets/dashboard_widgets.dart';

void main() {
  testWidgets('WavePageHeader menampilkan judul, tombol kembali, dan aksi', (tester) async {
    var backPressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WavePageHeader(
            eyebrow: 'TugasKu',
            title: 'Jadwal Kuliah',
            subtitle: '3 mata kuliah tersimpan',
            onBack: () => backPressed = true,
            actions: [
              IconButton(onPressed: () {}, icon: const Icon(Icons.add)),
            ],
          ),
        ),
      ),
    );

    expect(find.text('TUGASKU'), findsOneWidget);
    expect(find.text('Jadwal Kuliah'), findsOneWidget);
    expect(find.text('3 mata kuliah tersimpan'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    expect(backPressed, isTrue);
  });

  testWidgets('GradientFab dan AppButton merespons tap', (tester) async {
    var fabTapped = false;
    var btnTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          floatingActionButton: GradientFab(
            label: 'Tugas Baru',
            onPressed: () => fabTapped = true,
          ),
          body: Center(
            child: AppButton(
              label: 'Simpan Agenda',
              onPressed: () => btnTapped = true,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Tugas Baru'));
    await tester.tap(find.text('Simpan Agenda'));
    expect(fabTapped, isTrue);
    expect(btnTapped, isTrue);
  });
}
