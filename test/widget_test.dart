import 'package:flutter_test/flutter_test.dart';
import 'package:stepup_mobile/models/user.dart';

void main() {
  group('AppUser.fromJson', () {
    test('maps Laravel API user fields', () {
      final user = AppUser.fromJson({
        'id': 12,
        'name': 'Purbo',
        'email': 'purbo@example.com',
        'role': 'user',
        'status': 'active',
        'poin': '250',
        'foto_profile': null,
      });

      expect(user.id, 12);
      expect(user.name, 'Purbo');
      expect(user.email, 'purbo@example.com');
      expect(user.role, 'user');
      expect(user.status, 'active');
      expect(user.points, 250);
    });

    test('uses safe defaults for missing optional fields', () {
      final user = AppUser.fromJson({
        'id': '7',
        'name': 'Test',
        'email': 'test@example.com',
      });

      expect(user.id, 7);
      expect(user.points, 0);
      expect(user.role, isNull);
    });
  });
}
