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
}
