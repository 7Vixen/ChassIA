import 'package:app_flutter_projet/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.email', () {
    test('accepte une adresse valide', () {
      expect(Validators.email('amina@usthb.dz'), isNull);
      expect(Validators.email('  joueur+test@mail.co  '), isNull);
    });

    test('refuse une adresse vide', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
    });

    test('refuse une adresse sans arobase ou sans domaine', () {
      expect(Validators.email('amina.usthb.dz'), isNotNull);
      expect(Validators.email('amina@'), isNotNull);
      expect(Validators.email('@usthb.dz'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('accepte 6 caractères ou plus', () {
      expect(Validators.password('123456'), isNull);
      expect(Validators.password('motdepasse'), isNull);
    });

    test('refuse moins de 6 caractères', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password(''), isNotNull);
    });
  });

  group('Validators.username', () {
    test('accepte un pseudo valide', () {
      expect(Validators.username('amina'), isNull);
      expect(Validators.username('amina_92'), isNull);
    });

    test('refuse un pseudo trop court ou invalide', () {
      expect(Validators.username('am'), isNotNull);
      expect(Validators.username('amina b'), isNotNull);
      expect(Validators.username(''), isNotNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('accepte une confirmation identique', () {
      expect(Validators.confirmPassword('secret', 'secret'), isNull);
    });

    test('refuse une confirmation différente', () {
      expect(Validators.confirmPassword('secret', 'autre'), isNotNull);
      expect(Validators.confirmPassword('', 'secret'), isNotNull);
    });
  });

  group('Validators.friendCode', () {
    test('accepte un code alphanumérique de 4 à 12 caractères', () {
      expect(Validators.friendCode('K7M2QX'), isNull);
    });

    test('refuse un code vide ou mal formé', () {
      expect(Validators.friendCode(''), isNotNull);
      expect(Validators.friendCode('AB'), isNotNull);
      expect(Validators.friendCode('AB-CD'), isNotNull);
    });
  });
}
