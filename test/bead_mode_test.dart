import 'package:flutter_test/flutter_test.dart';
import 'package:tesbih_3d/services/tesbih_physics.dart';

void main() {
  group('setBeadMode keeps the total', () {
    test('99 -> 33 turns the surplus into rounds instead of clamping', () {
      final p = TesbihPhysics(
        beadMode: 99,
        initialCount: 47,
        initialRound: 2,
        initialLifetimeCount: 300,
      );
      p.setBeadMode(33);
      expect(p.beadMode, 33);
      expect(p.count, 14);
      expect(p.round, 3);
      expect(p.lifetimeCount, 300);
      // The 47 beads of the old round are now 1 whole 33-round + 14.
      expect((p.round - 2) * 33 + p.count, 47);
    });

    test('99 -> 33 at the last bead of a round', () {
      final p = TesbihPhysics(beadMode: 99, initialCount: 98);
      p.setBeadMode(33);
      expect(p.count, 32);
      expect(p.round, 2);
    });

    test('33 -> 99 keeps count and round', () {
      final p = TesbihPhysics(
        beadMode: 33,
        initialCount: 20,
        initialRound: 4,
        initialLifetimeCount: 152,
      );
      p.setBeadMode(99);
      expect(p.count, 20);
      expect(p.round, 4);
      expect(p.lifetimeCount, 152);
    });

    test('same mode is a no-op', () {
      final p = TesbihPhysics(beadMode: 99, initialCount: 50);
      p.setBeadMode(99);
      expect(p.count, 50);
      expect(p.round, 0);
    });
  });
}
