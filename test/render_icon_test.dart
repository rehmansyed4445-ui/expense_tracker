import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker/screens/splash_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rasterize Spendora tile from vector -> launcher + splash png', () async {
    Directory('assets/icon').createSync(recursive: true);

    const size = ui.Size(1024, 1024);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder); // was: Canvas(recorder)

    // Finished-state icon: card seated, arc drawn, sparkle popped, no twinkle.
    const painter = SpendoraIconPainter(
      cardSlide: 0,
      arcProgress: 1,
      sparkScale: 1,
      sparkRing: 1,
      twinkle: 0,
    );
    painter.paint(canvas, size);

    final picture = recorder.endRecording();
    final image = await picture.toImage(1024, 1024);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) {
      fail('toByteData returned null');
    }
    final bytes = data.buffer.asUint8List();
    File('assets/icon/app_icon.png').writeAsBytesSync(bytes);

    image.dispose();
    picture.dispose();

    stdout.writeln('Wrote assets/icon/app_icon.png (${bytes.length} bytes)');
  });
}
