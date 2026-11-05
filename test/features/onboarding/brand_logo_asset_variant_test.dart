import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'BrandLogo.png exposes 2.0x and 3.0x density variants in the bundle',
    () async {
      final AssetManifest manifest = await AssetManifest.loadFromAssetBundle(
        rootBundle,
      );
      final List<AssetMetadata> variants =
          manifest.getAssetVariants('assets/images/BrandLogo.png') ??
          const <AssetMetadata>[];
      expect(
        variants.map((AssetMetadata metadata) => metadata.key),
        containsAll(<String>[
          'assets/images/2.0x/BrandLogo.png',
          'assets/images/3.0x/BrandLogo.png',
        ]),
      );
    },
  );

  test(
    'BrandLogo.png resolves the expected variant per device pixel ratio',
    () async {
      final Map<double, String> expectedNameByDpr = <double, String>{
        1.0: 'assets/images/BrandLogo.png',
        2.0: 'assets/images/2.0x/BrandLogo.png',
        2.625: 'assets/images/3.0x/BrandLogo.png',
        2.75: 'assets/images/3.0x/BrandLogo.png',
      };

      for (final MapEntry<double, String> entry in expectedNameByDpr.entries) {
        final AssetBundleImageKey key =
            await const AssetImage('assets/images/BrandLogo.png').obtainKey(
              ImageConfiguration(
                devicePixelRatio: entry.key,
                bundle: rootBundle,
              ),
            );
        expect(key.name, entry.value, reason: 'devicePixelRatio ${entry.key}');
      }
    },
  );

  test(
    'BrandLogo.png variants carry the expected intrinsic pixel dimensions',
    () async {
      const Map<String, (int, int)> expectedSizeByPath = <String, (int, int)>{
        'assets/images/2.0x/BrandLogo.png': (398, 72),
        'assets/images/3.0x/BrandLogo.png': (597, 108),
      };

      for (final MapEntry<String, (int, int)> entry
          in expectedSizeByPath.entries) {
        final ByteData png = await rootBundle.load(entry.key);
        expect(
          png.getUint32(16, Endian.big),
          entry.value.$1,
          reason: 'width of ${entry.key}',
        );
        expect(
          png.getUint32(20, Endian.big),
          entry.value.$2,
          reason: 'height of ${entry.key}',
        );
      }
    },
  );
}
