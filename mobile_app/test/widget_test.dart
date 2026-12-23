import 'package:flutter_test/flutter_test.dart';
import 'package:billal_store/models/store_models.dart';
import 'package:billal_store/services/reminder_launcher.dart';

void main() {
  test('normalizeBdPhone handles +880 and 01 formats', () {
    expect(normalizeBdPhone('+8801712345678'), '01712345678');
    expect(normalizeBdPhone('01811223344'), '01811223344');
    expect(normalizeWhatsappPhone('01712345678'), '8801712345678');
  });

  test('ReminderLauncher builds Bengali message with store name and due', () {
    const customer = Customer(
      id: 1,
      name: 'করিম মিয়া',
      phone: '01712345678',
      whatsappPhone: '8801712345678',
      dueAmount: 125,
    );
    final msg = ReminderLauncher.buildReminderMessage(
      storeName: 'বিল্লাল স্টোর',
      customer: customer,
    );
    expect(msg, contains('বিল্লাল স্টোর'));
    expect(msg, contains('করিম মিয়া'));
    expect(msg, contains('125'));
  });
}
