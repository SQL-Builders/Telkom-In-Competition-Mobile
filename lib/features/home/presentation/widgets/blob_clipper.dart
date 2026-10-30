import 'package:flutter/material.dart';

class BlobClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();

    path.moveTo(size.width * 0.34, size.height * 0.04);

    // Lengkungan bagian atas
    path.cubicTo(
      size.width * 0.58,
      size.height * -0.02,
      size.width * 0.88,
      size.height * 0.08,
      size.width * 0.96,
      size.height * 0.29,
    );

    // Sisi kanan yang membulat
    path.cubicTo(
      size.width * 1.03,
      size.height * 0.49,
      size.width * 0.93,
      size.height * 0.76,
      size.width * 0.73,
      size.height * 0.90,
    );

    // Lengkungan bawah
    path.cubicTo(
      size.width * 0.54,
      size.height * 1.02,
      size.width * 0.29,
      size.height * 0.96,
      size.width * 0.16,
      size.height * 0.77,
    );

    // Sisi kiri
    path.cubicTo(
      size.width * 0.04,
      size.height * 0.59,
      size.width * 0.12,
      size.height * 0.38,
      size.width * 0.20,
      size.height * 0.20,
    );

    // Kembali ke titik awal
    path.cubicTo(
      size.width * 0.24,
      size.height * 0.11,
      size.width * 0.28,
      size.height * 0.06,
      size.width * 0.34,
      size.height * 0.04,
    );

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant BlobClipper oldClipper) => false;
}

class TopBlobClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();

    path.moveTo(size.width * 0.36, size.height * 0.02);

    path.cubicTo(
      size.width * 0.60,
      size.height * -0.04,
      size.width * 0.88,
      size.height * 0.10,
      size.width * 0.96,
      size.height * 0.32,
    );

    path.cubicTo(
      size.width * 1.02,
      size.height * 0.51,
      size.width * 0.86,
      size.height * 0.68,
      size.width * 0.70,
      size.height * 0.80,
    );

    path.cubicTo(
      size.width * 0.52,
      size.height * 0.94,
      size.width * 0.28,
      size.height * 0.88,
      size.width * 0.20,
      size.height * 0.69,
    );

    path.cubicTo(
      size.width * 0.12,
      size.height * 0.50,
      size.width * 0.19,
      size.height * 0.28,
      size.width * 0.25,
      size.height * 0.15,
    );

    path.cubicTo(
      size.width * 0.28,
      size.height * 0.09,
      size.width * 0.31,
      size.height * 0.04,
      size.width * 0.36,
      size.height * 0.02,
    );

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant TopBlobClipper oldClipper) => false;
}

class BackgroundBlobClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();

    path.moveTo(size.width * 0.30, size.height * 0.02);

    path.cubicTo(
      size.width * 0.57,
      size.height * -0.03,
      size.width * 0.91,
      size.height * 0.08,
      size.width * 0.98,
      size.height * 0.30,
    );

    path.cubicTo(
      size.width * 1.04,
      size.height * 0.49,
      size.width * 0.94,
      size.height * 0.75,
      size.width * 0.76,
      size.height * 0.90,
    );

    path.cubicTo(
      size.width * 0.58,
      size.height * 1.02,
      size.width * 0.32,
      size.height * 0.97,
      size.width * 0.18,
      size.height * 0.78,
    );

    path.cubicTo(
      size.width * 0.04,
      size.height * 0.59,
      size.width * 0.11,
      size.height * 0.38,
      size.width * 0.19,
      size.height * 0.20,
    );

    path.cubicTo(
      size.width * 0.22,
      size.height * 0.11,
      size.width * 0.25,
      size.height * 0.05,
      size.width * 0.30,
      size.height * 0.02,
    );

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant BackgroundBlobClipper oldClipper) => false;
}
