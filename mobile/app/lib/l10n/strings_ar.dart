// Every user-facing string lives here (Arabic only, SPEC §2).
abstract final class S {
  static const appTitle = 'PpFeez';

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

  static const error = 'حدث خطأ';
  static const cancel = 'إلغاء';
  static const save = 'حفظ';
  static const done = 'تم';
  static const next = 'التالي';
  static const skip = 'تخطٍّ';
  static const close = 'إغلاق';
  static const optional = 'اختياري';

  // Navigation
  static const navHome = 'الرئيسية';
  static const navTransfers = 'الحوالات';
  static const navFiles = 'الملفات';
  static const navAccount = 'الحساب';
  static const pull = 'سحب';
  static const pullFromGmail = 'سحب من Gmail';

  // Home
  static String hello(String name) => 'مرحباً $name';
  static const owner = 'صاحب الحساب';
  static const alerts = 'التنبيهات';
  static const search = 'بحث';
  static const totalRemaining = 'المتبقي الكلي';
  static const thisWeek = 'هذا الأسبوع';
  static const sendToFile = 'إرسال إلى ملف';
  static const recordPayment = 'تسجيل دفعة';
  static const latestTransfers = 'آخر الحوالات';
  static const seeAll = 'عرض الكل';
  static const noAlerts = 'لا توجد تنبيهات';
  static String needsNetAlert(int n) => '$n حوالة تحتاج صافي';
  static String updateAlert(String v) => 'تحديث متوفر: $v';

  // Transfers
  static const filterAll = 'الكل';
  static const filterUnsent = 'غير المُرسلة';
  static const filterSent = 'المُرسلة';
  static const filterNeedsNet = 'تحتاج صافي';
  static const searchHint = 'اسم، بريد، أو رقم معاملة';
  static const selectAll = 'تحديد الكل';
  static const clearSelection = 'إلغاء التحديد';
  static String selectedCount(int n) => 'محدد $n';
  static String sendN(int n) => 'إرسال $n إلى ملف…';
  static const longPressHint = 'اضغط مطوّلاً على حوالة لتحديدها';
  static const noTransfers = 'لا توجد حوالات هنا';
  static const noTransfersHint = 'اسحب الرسائل من Gmail لتظهر الحوالات';

  // Status badges
  static const unsent = 'لم تُرسل';
  static String sentToFiles(int n) => n == 1 ? 'أُرسلت' : 'أُرسلت إلى $n ملفات';
  static const needsNet = 'تحتاج صافي';

  // Send flow
  static const chooseFile = 'اختر الملف';
  static const defaultFile = 'الافتراضي';
  static const preview = 'المعاينة';
  static String willAdd(int n) => 'ستُضاف $n';
  static String alreadyIn(int n) => 'موجودة أصلاً $n';
  static String excludedNeedsNet(int n) => 'تحتاج صافي $n (تُستبعد)';
  static String rejectedN(int n) => 'لا يمكن إرسالها $n';
  static const send = 'إرسال';
  static String addedTo(int n, String file) => 'أُضيفت $n إلى $file';
  static const share = 'مشاركة';
  static const open = 'فتح';
  static const noFiles = 'لا توجد ملفات بعد';
  static const nothingToAdd = 'لا يوجد ما يُضاف';

  // Transaction details
  static const txnDetails = 'تفاصيل الحركة';
  static const netUsd = 'قيمة التحويل بالدولار (الصافي)';
  static const netInput = 'الصافي';
  static const feeInput = 'الرسوم';
  static const enterNetOrFee = 'أدخل الصافي أو الرسوم كما في رصيد PayPal';
  static const customer = 'العميل';
  static const noCustomer = 'بلا عميل';
  static const note = 'ملاحظة';
  static const sentToFilesTitle = 'أُرسلت إلى';
  static const notSentYet = 'لم تُرسل إلى أي ملف بعد';
  static const originalMessage = 'الرسالة الأصلية';
  static const senderEmail = 'بريد المرسل';
  static const recipientEmail = 'بريد المستلم';
  static const date = 'التاريخ';
  static const txnId = 'رقم المعاملة';
  static const subject = 'البيان';
  static const messageStatus = 'الحالة في الرسالة';
  static const saved = 'حُفظ';
  static const invalidAmount = 'مبلغ غير صالح';

  // Files
  static const files = 'الملفات';
  static const addExisting = 'إضافة ملف موجود';
  static const newFromTemplate = 'ملف جديد من القالب';
  static const fileTitle = 'عنوان الملف';
  static const remaining = 'المتبقي';
  static const netAfterCommission = 'الصافي بعد العمولة';
  static const grossBeforeCommission = 'الإجمالي قبل العمولة';
  static const commission = 'العمولة';
  static const paymentsPaid = 'الدفعات المدفوعة';
  static const paymentsCount = 'عدد الدفعات';
  static const sentTotal = 'معاملات الإرسال';
  static const transfersCount = 'عدد الحوالات';
  static const rate = 'النسبة';
  static const lastWrite = 'آخر كتابة';
  static const never = 'لم يُكتب بعد';
  static const daily = 'يومي';
  static const weekly = 'أسبوعي';
  static const monthly = 'شهري';
  static const addedTransfers = 'الحوالات المضافة';
  static const summary = 'الملخص';
  static const latestRows = 'آخر الصفوف المضافة';
  static const setDefault = 'تعيين كافتراضي';
  static const isDefault = 'الملف الافتراضي';
  static const editRate = 'تعديل النسبة';
  static const rateInvalid = 'أدخل نسبة بين 0 و100، بمنزلتين عشريتين على الأكثر';
  static const noRows = 'لم يُضف شيء لهذا الملف بعد';
  static const sheet = 'الورقة';

  // Payment
  static const file = 'الملف';
  static const amount = 'المبلغ';
  static const fullRemaining = 'كامل المتبقي';
  static const method = 'الطريقة';
  static const network = 'الشبكة/المنصة';
  static const payTxId = 'رقم حوالة الدفعة (TxID)';
  static const wallet = 'عنوان المحفظة';
  static const remainingBefore = 'المتبقي قبل';
  static const remainingAfter = 'المتبقي بعد';
  static const paymentSaved = 'سُجّلت الدفعة';
  static const chooseFileFirst = 'أضف ملفاً أولاً';

  // Customers
  static const customers = 'العملاء';
  static const addCustomer = 'إضافة عميل';
  static const name = 'الاسم';
  static const phone = 'الهاتف';
  static const linkFile = 'ربط ملف';
  static const noLinkedFile = 'بلا ملف';
  static const noCustomers = 'لا يوجد عملاء';
  static const customersHint = 'العملاء اختياريون: لكل عميل ملف خاص به';

  // Account / settings
  static const account = 'الحساب والإعدادات';
  static const gmailAccounts = 'حسابات Gmail';
  static const addGmail = 'إضافة حساب Gmail';
  static const email = 'البريد';
  static const appPassword = 'كلمة مرور التطبيق';
  static const appPasswordSteps =
      '١. فعّل التحقق بخطوتين في حساب Google.\n٢. افتح «كلمات مرور التطبيقات» وأنشئ واحدة باسم PpFeez.\n٣. انسخ الرمز المكوّن من 16 حرفاً والصقه هنا.';
  static const lastPull = 'آخر سحب';
  static const paypalDomains = 'نطاقات PayPal الإضافية';
  static const domainsHint = 'مثال: paypal.de, paypal.fr';
  static const feeEstimate = 'تقدير الرسوم';
  static const feeEstimateHint =
      'نسبة ومبلغ ثابت، يُقترح ولا يُعتمد إلا بتأكيد';
  static const feePercent = 'النسبة %';
  static const feeFixed = 'المبلغ الثابت';
  static const appLock = 'قفل التطبيق (بصمة/رمز)';
  static const hideRecents = 'إخفاء المحتوى في التطبيقات الأخيرة';
  static const unlock = 'فتح القفل';
  static const unlockReason = 'افتح PpFeez';
  static const lockUnavailable =
      'لا يوجد قفل شاشة أو بصمة على الهاتف؛ أضف واحداً من إعدادات الهاتف أولاً.';
  static const backup = 'النسخ الاحتياطي';
  static const exportBackup = 'تصدير نسخة';
  static const importBackup = 'استيراد نسخة';
  static const backupSaved = 'حُفظت النسخة. كلمات مرور Gmail ليست فيها.';
  static const backupRestored =
      'استُعيدت البيانات. أعد إدخال كلمة مرور التطبيق لكل حساب Gmail، وأعد اختيار ملفات الإكسل إن كان هاتفاً جديداً.';
  static const importWarning =
      'سيحلّ محتوى النسخة محل كل البيانات الحالية في التطبيق (ملفات الإكسل نفسها لا تتغير). متابعة؟';
  static const backupInvalid =
      'هذا الملف ليس نسخة احتياطية من PpFeez، أو من إصدار آخر. لم يتغير شيء.';
  static const backupFailed = 'فشلت العملية';
  static const updates = 'التحديثات';
  static const checkNow = 'فحص الآن';
  static const autoCheck = 'الفحص التلقائي عند التشغيل';
  static const upToDate = 'أنت على أحدث إصدار';
  static String newVersion(String v) => 'الإصدار $v متوفر';
  static const install = 'تنزيل وتثبيت';
  static const about = 'حول';
  static String version(String v) => 'الإصدار $v';
  static const security = 'الأمان';
  static const general = 'عام';

  // Pull
  static const pullRange = 'نطاق السحب';
  static const rangeNew = 'الجديد فقط';
  static const rangeLast30 = 'آخر 30 يوماً';
  static const rangeAll = 'الكل';
  static const startPull = 'ابدأ السحب';
  static String pullProgress(int a, int b) => 'جُلبت $a من $b';
  static String pullDone(int n, int ignored) =>
      'حوالات جديدة: $n · متجاهلة: $ignored';
  static const noMailbox = 'أضف حساب Gmail أولاً';
  static const mailbox = 'الحساب';

  // Onboarding
  static const welcomeTitle = 'أهلاً بك في PpFeez';
  static const welcomeBody =
      'اسحب حوالات PayPal من Gmail، وأرسلها إلى ملفات Excel بضغطة. كل البيانات على هاتفك فقط.';
  static const start = 'ابدأ';
  static const linkGmailTitle = 'اربط Gmail';
  static const linkGmailBody =
      'بكلمة مرور تطبيق، للقراءة فقط. يمكنك فعل ذلك لاحقاً من الحساب.';
  static const addLedgerTitle = 'ملف الـ Ledger الافتراضي';
  static const addLedgerBody =
      'اختر ملف Excel الحالي أو أنشئ ملفاً جديداً من القالب.';

  static String sheetName(String currency) => switch (currency) {
    'USD' => 'دولار',
    'ILS' => 'شيكل',
    'EUR' => 'يورو',
    _ => currency,
  };
  static String estimate(String v) => 'مقترح: $v (اضغط للاعتماد)';
}
