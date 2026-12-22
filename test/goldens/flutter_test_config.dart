import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reference images are made and compared on Linux (CI) and must match exactly
/// there. Elsewhere text and anti-aliasing render a little differently, so a
/// local run allows [offLinuxTolerance] of the pixels to differ. Never update
/// references off Linux.
const offLinuxTolerance = 0.005;

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final exact = goldenFileComparator;
  if (!Platform.isLinux && exact is LocalFileComparator) {
    goldenFileComparator = TolerantComparator(
      exact.basedir.resolve('x_test.dart'),
    );
  }
  await testMain();
}

class TolerantComparator extends LocalFileComparator {
  TolerantComparator(super.testFile);

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) => throw StateError(
    'Update reference images on Linux only (CI renders on Linux).',
  );

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= offLinuxTolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
