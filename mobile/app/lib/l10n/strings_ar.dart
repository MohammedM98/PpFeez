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
}
