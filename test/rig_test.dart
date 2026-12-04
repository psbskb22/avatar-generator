import 'dart:convert';

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:avatar_generator/app/rig/avatar_parts.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_game_engine/just_game_engine.dart';

void main() {
  final partNames = {for (final part in allAvatarParts) part.name};

  test('every part has a different name', () {
    expect(partNames, hasLength(allAvatarParts.length));
  });

  for (final shape in BodyShape.values) {
    group('the $shape skeleton', () {
      final file = avatarSkeleton(shape);

      test('loads, and its path names its shape', () {
        final data = Skeleton2DData.of(file);
        expect(data.slotCount, avatarSlotNames.length);
        expect(shapeOfSkeletonPath(skeletonPathFor(shape)), shape);
      });

      test('reads back from JSON as it was written', () {
        final again = Skeleton2DFile.parse(file.encode());
        expect(again.bones.map((b) => b.name), file.bones.map((b) => b.name));
        expect(again.clips.keys, file.clips.keys);
      });

      test('draws only parts there are', () {
        for (final skin in file.skins) {
          for (final slot in skin.attachments.values) {
            for (final attachment in slot.values) {
              expect(partNames, contains(attachment.image));
            }
          }
        }
      });

      test('has a clip for every move, moving only its own bones', () {
        final bones = {for (final bone in file.bones) bone.name};
        for (final move in AvatarMove.values) {
          final clip = file.clips[move.name];
          expect(clip, isNotNull, reason: move.name);
          expect(clip!.loop, isTrue);
          expect(clip.duration, greaterThan(0));
          expect(bones, containsAll(clip.bones.keys), reason: move.name);
        }
      });
    });
  }

  test('dresses every avatar in parts its slots hold', () {
    final slotParts = avatarSlotParts;
    for (var seed = 0; seed < 300; seed++) {
      final avatar = randomAvatar(SeededRandom(seed));
      final worn = avatarAttachments(avatar);
      for (final MapEntry(key: slot, value: part) in worn.entries) {
        expect(slotParts.keys, contains(slot));
        if (part.isNotEmpty) {
          expect(slotParts[slot], contains(part), reason: '$slot: $part');
        }
      }
      expect(avatarSlotColors(avatar), hasLength(avatarSlotNames.length));
    }
  });

  test('a hat hides the top of the hair', () {
    const avatar = Avatar(hair: HairStyle.short, accessory: Accessory.beanie);
    expect(avatarAttachments(avatar)['hairFront'], '');
    expect(
      avatarAttachments(
        avatar.copyWith(accessory: Accessory.none),
      )['hairFront'],
      isNotEmpty,
    );
  });

  test('the animator can go from any move to any other', () {
    final graph = jsonDecode(avatarAnimatorGraph()) as Map<String, Object?>;
    final states = [
      for (final state in graph['states']! as List) (state as Map)['name'],
    ];
    expect(states, [for (final move in AvatarMove.values) move.name]);
    final transitions = graph['transitions']! as List;
    expect(
      transitions,
      hasLength(AvatarMove.values.length * (AvatarMove.values.length - 1)),
    );
    expect(() => AnimatorGraph.parse(avatarAnimatorGraph()), returnsNormally);
  });
}
