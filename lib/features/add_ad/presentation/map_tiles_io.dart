import 'dart:io';

bool get showMapTiles => Platform.environment['FLUTTER_TEST'] != 'true';
