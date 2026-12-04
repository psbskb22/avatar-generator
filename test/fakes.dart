import 'dart:async';
import 'dart:ui';

import 'package:avatar_generator/app/avatar/avatar_export.dart';
import 'package:avatar_generator/app/avatar/avatar_store.dart';
import 'package:avatar_generator/app/avatar/dicebear_api.dart';

/// A small SVG with the metadata DiceBear puts in every avatar.
String sampleSvg({
  String title = 'Adventurer',
  String creator = 'Lisa Wischofsky',
  String license = 'CC BY 4.0',
  String fill = '#ff8800',
}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
    '<metadata xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#" '
    'xmlns:dc="http://purl.org/dc/elements/1.1/"><rdf:RDF><rdf:Description>'
    '<dc:title>$title</dc:title><dc:creator>$creator</dc:creator>'
    '<dc:rights>Remix of „$title” (https://example.com) by „$creator”, '
    'licensed under „$license” (https://example.com/license)</dc:rights>'
    '</rdf:Description></rdf:RDF></metadata>'
    '<rect width="100" height="100" fill="$fill"/></svg>';

/// Answers each fetch through [handler], and records what was asked.
class FakeDiceBearApi implements DiceBearApi {
  FakeDiceBearApi([Future<String> Function(String style, String seed)? handler])
    : handler = handler ?? ((style, seed) async => sampleSvg());

  Future<String> Function(String style, String seed) handler;
  final calls = <(String style, String seed)>[];

  @override
  Future<String> fetchSvg(String style, String seed) {
    calls.add((style, seed));
    return handler(style, seed);
  }

  @override
  void close() {}
}

class FakeExporter implements AvatarExporter {
  FakeExporter({this.canShare = true});

  @override
  final bool canShare;

  final shared = <Avatar>[];
  final saved = <Avatar>[];

  /// What [save] does; by default it says where it saved.
  FutureOr<String> Function(Avatar avatar) onSave = (_) =>
      'Saved to Pictures/Avatar Generator';

  @override
  Future<void> share(Avatar avatar, {Rect? origin}) async => shared.add(avatar);

  @override
  Future<String> save(Avatar avatar) async {
    saved.add(avatar);
    return onSave(avatar);
  }
}
