import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance/core/utils/money.dart';
import 'package:personal_finance/core/utils/validators.dart';
import 'package:personal_finance/features/settings/domain/app_settings.dart';

void main() {
  group('Money.parseToMinor', () {
    test('parses whole numbers and decimals into minor units', () {
      expect(Money.parseToMinor('0'), 0);
      expect(Money.parseToMinor('12'), 1200);
      expect(Money.parseToMinor('12.5'), 1250);
      expect(Money.parseToMinor('12.05'), 1205);
      expect(Money.parseToMinor('  1,250.99 '), 125099);
      expect(Money.parseToMinor('7.'), 700);
    });

    test('avoids floating point rounding errors', () {
      // 0.1 + 0.2 as doubles is 0.30000000000000004; minor units stay exact.
      expect(Money.parseToMinor('0.1')! + Money.parseToMinor('0.2')!, 30);
      expect(Money.parseToMinor('19.99'), 1999);
    });

    test('rejects invalid input', () {
      for (final input in ['', ' ', 'abc', '-5', '1.234', '1.2.3', '.', '1e5']) {
        expect(Money.parseToMinor(input), isNull, reason: input);
      }
    });

    test('toInputText round-trips', () {
      expect(Money.toInputText(1200), '12');
      expect(Money.toInputText(1205), '12.05');
      expect(Money.parseToMinor(Money.toInputText(987654)), 987654);
    });
  });

  group('DecimalInputFormatter', () {
    final formatter = DecimalInputFormatter();
    TextEditingValue apply(String oldText, String newText) => formatter.formatEditUpdate(
      TextEditingValue(text: oldText),
      TextEditingValue(text: newText),
    );

    test('accepts valid partial input', () {
      expect(apply('', '1').text, '1');
      expect(apply('1', '1.').text, '1.');
      expect(apply('1.', '1.5').text, '1.5');
      expect(apply('1.5', '1.55').text, '1.55');
    });

    test('blocks a third decimal, letters and a second dot', () {
      expect(apply('1.55', '1.555').text, '1.55');
      expect(apply('1', '1a').text, '1');
      expect(apply('1.5', '1.5.').text, '1.5');
    });
  });

  group('CurrencyFormatter', () {
    test('formats with the currency symbol and local grouping', () {
      expect(CurrencyFormatter(AppCurrency.usd).format(123456789), r'$1,234,567.89');
      // Indian grouping: lakhs and crores.
      expect(CurrencyFormatter(AppCurrency.inr).format(123456789), '₹12,34,567.89');
    });

    test('signed() marks direction', () {
      final f = CurrencyFormatter(AppCurrency.usd);
      expect(f.signed(500), r'+$5.00');
      expect(f.signed(-500), r'−$5.00');
    });
  });

  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
      expect(Validators.email(' user@example.com '), isNull);
    });

    test('new password requires minimum length; existing only non-empty', () {
      expect(Validators.newPassword('12345'), isNotNull);
      expect(Validators.newPassword('123456'), isNull);
      expect(Validators.existingPassword(''), isNotNull);
      expect(Validators.existingPassword('1'), isNull);
    });

    test('amount rejects empty, zero, negative and too many decimals', () {
      expect(Validators.amount(''), 'Please enter an amount.');
      expect(Validators.amount('0'), 'Amount must be greater than zero.');
      expect(Validators.amount('-4'), isNotNull);
      expect(Validators.amount('4.567'), isNotNull);
      expect(Validators.amount('4.56'), isNull);
      expect(Validators.amount('0', allowZero: true), isNull);
      expect(Validators.amount('9999999999'), 'That amount is too large.');
    });

    test('name trims whitespace and limits length', () {
      expect(Validators.name('   '), isNotNull);
      expect(Validators.name('A' * 41), isNotNull);
      expect(Validators.name(' Asha '), isNull);
    });
  });
}
