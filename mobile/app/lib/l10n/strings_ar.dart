// Every user-facing string lives here (Arabic only, SPEC §2).
abstract final class S {
  static const appTitle = 'PpFeez';
  static const comingSoon = 'قيد البناء';

  // Updates (SPEC §10)
  static const updateDownloadFailed =
      'تعذّر تنزيل التحديث. تحقق من الاتصال وأعد المحاولة.';
  static const updateChecksumMismatch =
      'ملف التحديث تالف أو غير مطابق (فشل التحقق من SHA-256)، فحُذف ولم يُثبَّت.';
  static const updateBackupFailed =
      'تعذّر حفظ نسخة احتياطية من البيانات، فلم يُثبَّت التحديث.';
  static const updateAllowInstalls =
      'فعّل «السماح من هذا المصدر» لتطبيق PpFeez في الإعدادات التي فُتحت، ثم أعد المحاولة.';
  static const updateInstallFailed = 'تعذّر فتح مثبّت أندرويد.';
  // Excel ledger (SPEC §6). Every error means nothing was written.
  static const ledgerUnreadable =
      'تعذّر فتح الملف. تأكد أنه ملف Excel ‏(.xlsx) سليم وأن التطبيق ما زال يملك إذن الوصول إليه.';
  static const ledgerNoSheets =
      'لا يحوي الملف أي ورقة حوالات بشكل الدفتر (دولار/شيكل/يورو).';
  static String ledgerMissingColumn(String sheet, String column) =>
      'الملف لا يطابق شكل الدفتر: العمود «$column» غير موجود في ورقة «$sheet». لم يُكتب شيء.';
  static String ledgerMissingRate(String sheet) =>
      'لا توجد نسبة العمولة في الخلية M1 من ورقة «$sheet». لم يُكتب شيء.';
  static String ledgerMissingTotals(String sheet) =>
      'لم توجد كتلة الإجماليات في ورقة «$sheet». لم يُكتب شيء.';
  static String ledgerMissingRow(String sheet, int row) =>
      'الصف $row غير موجود في ورقة «$sheet». لم يُكتب شيء.';
  static String ledgerFormulaCell(String sheet, String cell) =>
      'الخلية $cell في ورقة «$sheet» فيها معادلة ولا يكتب التطبيق فوقها. لم يُكتب شيء.';
  static String ledgerRowNotEmpty(String sheet, int row) =>
      'الصف $row في ورقة «$sheet» فيه بيانات بلا «قيمة التحويل»؛ أكمله أو امسحه في Excel. لم يُكتب شيء.';
  static String ledgerNoSheetForCurrency(String currency) =>
      'لا توجد ورقة لهذه العملة ($currency) في الملف';
  static String ledgerFull(String sheet, int free) =>
      'الملف ممتلئ: بقي في ورقة «$sheet» $free صفاً فقط. ابدأ ملفاً جديداً.';
  static const ledgerNearlyFull = 'الملف قارب الامتلاء — ابدأ ملفاً جديداً';
  static const ledgerWriteFailed =
      'فشلت الكتابة إلى الملف، والملف الأصلي سليم.';
  static const ledgerCancelled = 'لم يُختر مكان لحفظ الملف.';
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
