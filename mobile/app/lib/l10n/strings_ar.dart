// Every user-facing string lives here (Arabic only, SPEC §2).
abstract final class S {
  static const appTitle = 'PpFeez';
  static const comingSoon = 'قيد البناء';

  // ----- Gmail (session 3) -----
  static const mailOffline = 'لا يوجد اتصال بالإنترنت';
  static const mailConnection =
      'تعذّر الاتصال بخادم البريد. تحقق من الإنترنت ثم أعد المحاولة';
  static const mailAuthFailed =
      'فشل تسجيل الدخول. تأكد من عنوان البريد ومن كلمة مرور التطبيق (16 حرفاً) وأن التحقق بخطوتين مفعّل';
  static const mailImapDisabled =
      'خدمة IMAP غير مفعّلة في حساب Gmail. فعّلها من إعدادات Gmail ← إعادة التوجيه وPOP/IMAP';
  static const mailNoPassword = 'كلمة مرور التطبيق غير محفوظة لهذا البريد';
  static const mailFolderMissing = 'مجلد البريد غير موجود في الحساب';
  static const mailNotFound = 'حساب البريد غير موجود';
  static const mailLabelRequired = 'التسمية مطلوبة';
  static const mailInvalidEmail = 'عنوان البريد غير صالح';
  static const mailPasswordRequired = 'كلمة مرور التطبيق مطلوبة';
  static const mailEmailExists = 'هذا البريد مضاف مسبقاً';
  static const rangeDays = 'عدد الأيام يجب أن يكون بين 1 و3650';
  static const rangeOrder = 'تاريخ البداية بعد تاريخ النهاية';
  static const rangeFuture = 'لا يمكن اختيار تاريخ في المستقبل';

  /// Arabic text for a stored `raw_emails.reason`.
  static String mailReason(String reason) {
    if (reason.startsWith('missing_field:')) {
      final f = switch (reason.substring(14)) {
        'paypal_txn_id' => 'رقم المعاملة',
        'gross' => 'المبلغ والعملة',
        final other => other,
      };
      return 'تعذّر استخراج حقل إلزامي: $f';
    }
    return switch (reason) {
      'not_paypal_sender' => 'المرسل ليس عنوان PayPal',
      'no_auth_results' =>
        'لا توجد نتيجة تحقق من Gmail (Authentication-Results)',
      'dkim_fail' =>
        'فشل التحقق من توقيع PayPal (DKIM) — قد تكون الرسالة مزوّرة',
      'unknown_paypal_domain' =>
        'نطاق PayPal غير معروف — أضفه في الإعدادات إن كنت تثق به',
      'not_transactional' => 'رسالة PayPal غير مالية',
      'duplicate_txn' => 'المعاملة موجودة مسبقاً',
      'generic_parser' => 'صيغة غير معروفة — راجع البيانات',
      'hold_notice' => 'إشعار حجز مبلغ لمعاملة غير موجودة بعد',
      'hold_applied' => 'إشعار حجز (أصبحت المعاملة «قيد الانتظار»)',
      'cleared' => 'اكتملت المعاملة (حُدّثت حالتها)',
      _ => reason,
    };
  }
}
