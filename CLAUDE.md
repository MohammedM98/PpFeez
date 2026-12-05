# PpFeez — تعليمات لجلسات Claude Code

المستودع فيه برنامجان:
- **سطح المكتب** (Tauri + React + Rust): `src/`، `src-tauri/`، المواصفات `docs/SPEC.md`. الفرع `desktop`.
- **تطبيق الهاتف** (Flutter، أندرويد): `mobile/`. الفرع `mobile`.

## جلسات تطبيق الهاتف
1. اقرأ `mobile/SPEC-MOBILE.md` كاملاً قبل أي عمل، وتحقق من «سجل الجلسات» (القسم 13) لمعرفة ما أُنجز.
2. المهارات: `ponytail` دائماً؛ `ui-ux-pro-max` و`frontend-design` للواجهة؛ في آخر الجلسة `ponytail-review` أو `code-review`، و`security-review` قبل أي إصدار.
3. لا تعدّل كود سطح المكتب. انقل منطقه (Rust) إلى Dart عند الحاجة مع اختباراته.
4. التزم بالواجهات في `lib/ledger/ledger.dart` و`lib/mail/mail.dart` و`lib/update/update.dart`؛ تغييرها يُكتب في المواصفات.
5. المال أعداد صحيحة بالسنت (`lib/core/money.dart`)، لا `double`. النصوص في `lib/l10n/strings_ar.dart`.
6. لا ترفع ملفات Excel حقيقية، ولا رسائل حقيقية، ولا keystore، ولا كلمات مرور.
7. في النهاية: أضف سطراً في «سجل الجلسات» بما أُنجز وما بقي.

## أوامر (من `mobile/app`)
```bash
# Flutter يثبّته سكربت إعداد البيئة في /opt/flutter (الإصدار في .github/workflows/mobile.yml)
flutter pub get
dart run build_runner build                # بعد تعديل جداول drift (الملف المولّد يُرفع)
flutter analyze && flutter test
```
بناء APK والإصدارات في GitHub Actions: `.github/workflows/mobile.yml`.
