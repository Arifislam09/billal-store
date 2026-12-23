import 'package:url_launcher/url_launcher.dart';

import '../models/store_models.dart';

/// Launches WhatsApp or SMS app pre-filled with a Bengali Baki reminder.
class ReminderLauncher {
  static String buildReminderMessage({
    required String storeName,
    required Customer customer,
  }) {
    final due = customer.dueAmount == customer.dueAmount.roundToDouble()
        ? customer.dueAmount.toInt().toString()
        : customer.dueAmount.toStringAsFixed(2);
    return 'আসসালামু আলাইকুম ${customer.name}, '
        '$storeName-এ আপনার মোট বাকি $due টাকা। '
        'অনুগ্রহ করে সুবিধামতো বাকি টাকা পরিশোধ করার অনুরোধ রইল। ধন্যবাদ।';
  }

  static Future<bool> sendWhatsApp({
    required Customer customer,
    required String message,
  }) async {
    final waPhone = normalizeWhatsappPhone(customer.phone);
    final encoded = Uri.encodeComponent(message);
    final uri = Uri.parse('https://wa.me/$waPhone?text=$encoded');
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }

  static Future<bool> sendSms({
    required Customer customer,
    required String message,
  }) async {
    final phone = normalizeBdPhone(customer.phone);
    final uri = Uri(
      scheme: 'sms',
      path: phone,
      queryParameters: {'body': message},
    );
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri);
    }
    return false;
  }

  static Future<bool> callCustomer(Customer customer) async {
    final phone = normalizeBdPhone(customer.phone);
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri);
    }
    return false;
  }
}
