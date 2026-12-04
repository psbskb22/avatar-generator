import 'dart:convert';

import 'package:avatar_generator/app/avatar/avatar_styles.dart';
import 'package:avatar_generator/app/avatar/dicebear_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fakes.dart';

void main() {
  group('DiceBearApi.avatarUri', () {
    test('asks the 9.x API for an SVG of the style', () {
      final uri = DiceBearApi.avatarUri('pixel-art', 'Felix');
      expect(
        uri.toString(),
        'https://api.dicebear.com/9.x/pixel-art/svg?seed=Felix',
      );
    });

    test('encodes the whole name into the seed', () {
      // Before, "Tom&Jerry" reached DiceBear as the seed "Tom".
      final uri = DiceBearApi.avatarUri('initials', 'Tom&Jerry #1');
      expect(uri.queryParameters, {'seed': 'Tom&Jerry #1'});
      expect(uri.query, 'seed=Tom%26Jerry+%231');
    });
  });

  group('DiceBearApi.fetchSvg', () {
    test('returns the SVG of a successful answer', () async {
      final api = DiceBearApi(
        client: MockClient((request) async {
          expect(request.url.path, '/9.x/micah/svg');
          // As DiceBear sends it: UTF-8, with no charset in the header.
          return http.Response.bytes(
            utf8.encode(sampleSvg(creator: 'Zoë')),
            200,
            headers: {'content-type': 'image/svg+xml'},
          );
        }),
      );
      final svg = await api.fetchSvg('micah', 'Ann');
      expect(svg, startsWith('<svg'));
      expect(
        AvatarCredit.fromSvg(svg).toString(),
        'Adventurer by Zoë, CC BY 4.0',
      );
    });

    test('throws on an error answer, such as an unknown style', () async {
      final api = DiceBearApi(
        client: MockClient((_) async => http.Response('Not found', 404)),
      );
      await expectLater(
        api.fetchSvg('mn', 'Ann'),
        throwsA(
          isA<DiceBearException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.style, 'style', 'mn'),
        ),
      );
    });
  });

  group('AvatarCredit', () {
    test('reads the title, artist and licence from the SVG', () {
      final credit = AvatarCredit.fromSvg(sampleSvg())!;
      expect(credit.title, 'Adventurer');
      expect(credit.creator, 'Lisa Wischofsky');
      expect(credit.license, 'CC BY 4.0');
      expect(credit.toString(), 'Adventurer by Lisa Wischofsky, CC BY 4.0');
    });

    test('unescapes XML entities', () {
      final credit = AvatarCredit.fromSvg(
        sampleSvg(title: 'Big Ears', creator: 'The Visual Team &amp; Co'),
      )!;
      expect(credit.creator, 'The Visual Team & Co');
    });

    test('leaves the licence out when the rights do not name one', () {
      const svg =
          '<svg><dc:title>Initials</dc:title><dc:creator>DiceBear</dc:creator></svg>';
      expect(AvatarCredit.fromSvg(svg).toString(), 'Initials by DiceBear');
    });

    test('is null without a title or an artist', () {
      expect(AvatarCredit.fromSvg('<svg></svg>'), isNull);
    });
  });

  group('avatarStyles', () {
    test('are unique and leave out "mn", which DiceBear does not have', () {
      expect(avatarStyles.toSet(), hasLength(avatarStyles.length));
      expect(avatarStyles, isNot(contains('mn')));
      expect(avatarStyles, hasLength(19));
    });

    test('read as words', () {
      expect(styleLabel('pixel-art-neutral'), 'Pixel Art Neutral');
      expect(styleLabel('avataaars'), 'Avataaars');
    });
  });
}
