import 'dart:io';
import 'package:image/image.dart' as img;

/// Writes a 1152x1152 fully-transparent PNG. A freshly built Image is
/// all-zero bytes (RGBA 0,0,0,0), so encodePng yields an invisible bitmap.
/// Android 12+ uses this as windowSplashScreenAnimatedIcon -> nothing draws
/// over the splash background color, i.e. no icon at all.
void main() {
  Directory('assets/splash').createSync(recursive: true);

  final image = img.Image(width: 1152, height: 1152);
  final out = File('assets/splash/splash_logo.png');
  out.writeAsBytesSync(img.encodePng(image));

  stdout.writeln(
    'Wrote ${out.path} (${out.lengthSync()} bytes, fully transparent)',
  );
}
