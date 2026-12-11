import { expect, test, type Page } from '@playwright/test';

/*
 * 0.7.0 — the Excel ledger (docs/PLAN-excel-ledger.md, SPEC 6.8.7). Mock: the default ledger
 * «December-Paypal12» (legacy layout) has 27 rows in «PayPal Transfers», Emily Carter's transfer among
 * them; «دفتر هشام الزعبي» is the customer's own. Picks go to the file in the order they were picked.
 */

const inbox = (page: Page) => page.locator('table[aria-label="الوارد"]');
const txnRow = (page: Page, name: string) => inbox(page).locator('tbody tr[data-key]').filter({ hasText: name });
const sheet = (page: Page) => page.locator('table[aria-label="ورقة PayPal Transfers"]');
const sheetRows = (page: Page) => sheet(page).locator('tbody tr[data-key]');
const sheetRow = (page: Page, text: string) => sheetRows(page).filter({ hasText: text });
const toast = (page: Page, text: string | RegExp) => page.locator('[role=alertdialog]').filter({ hasText: text });
const sendDialog = (page: Page) => page.getByRole('dialog', { name: 'إرسال إلى Excel' });
const order = (page: Page) => sendDialog(page).getByRole('list', { name: 'ترتيب الإرسال' }).getByRole('listitem');
/** a figure of the strip, by its label */
const fig = (page: Page, label: string) =>
  page.getByRole('region', { name: 'أرقام الدفتر USD' }).locator('div.flex-auto').filter({ has: page.getByText(label, { exact: true }) }).locator('div').nth(1);
const pick = (page: Page, name: string) => txnRow(page, name).getByRole('checkbox').check({ force: true });
/** the names of the last n rows of the sheet, in the file's order */
const lastNames = async (page: Page, n: number) => {
  const names = await sheetRows(page).locator('td:nth-child(4) > :first-child').allTextContents();
  return names.slice(-n).map((s) => s.trim());
};

for (const theme of ['dark', 'light'] as const) {
  test(`0.7.0 send in the order picked, reorder, then edit the ledger (${theme})`, async ({ page }) => {
    const errors: string[] = [];
    page.on('pageerror', (e) => errors.push(e.message));
    await page.goto(`/?theme=${theme}#/ledger`);
    await expect(sheetRows(page)).toHaveCount(27);
    const remaining0 = await fig(page, 'المتبقي').textContent();

    // three unassigned transfers, picked out of the table's order: the order shows on each checkbox
    await page.goto(`/?theme=${theme}#/transactions`);
    await pick(page, 'John Doe');
    await pick(page, 'Lucas Brown');
    await pick(page, 'Rachel Levi');
    await expect(txnRow(page, 'John Doe').locator('[data-pick]')).toHaveText('الترتيب 1');
    await expect(txnRow(page, 'Lucas Brown').locator('[data-pick]')).toHaveText('الترتيب 2');
    await expect(txnRow(page, 'Rachel Levi').locator('[data-pick]')).toHaveText('الترتيب 3');
    await expect(page.getByRole('toolbar', { name: 'إجراءات جماعية' }).getByRole('button', { name: /إرسال إلى Excel/ })).toBeVisible();

    // the dialog lists them in that order, with the numbers they will take in the sheet
    await page.getByRole('toolbar', { name: 'إجراءات جماعية' }).getByRole('button', { name: /إرسال إلى Excel/ }).click();
    await expect(sendDialog(page)).toBeVisible();
    await expect(sendDialog(page).getByTestId('ledger-target')).toHaveText('December-Paypal12');
    await expect(order(page)).toHaveCount(3);
    await expect(order(page).nth(0)).toContainText('John Doe');
    await expect(order(page).nth(0)).toContainText('#28');
    await expect(order(page).nth(1)).toContainText('Lucas Brown');
    await expect(order(page).nth(1)).toContainText('سحب إلى بنك/بطاقة — بلا صافٍ');
    await expect(order(page).nth(2)).toContainText('Rachel Levi');
    await page.screenshot({ animations: 'disabled', path: `e2e/screenshots/${theme}-57-ledger-send.png` });

    // ↑ moves Rachel before Lucas; «عكس الترتيب» twice comes back
    await sendDialog(page).getByRole('button', { name: 'تقديم Rachel Levi' }).click();
    await expect(order(page).nth(1)).toContainText('Rachel Levi');
    await expect(order(page).nth(1)).toContainText('#29');
    await sendDialog(page).getByRole('button', { name: 'عكس الترتيب' }).click();
    await expect(order(page).nth(0)).toContainText('Lucas Brown');
    await sendDialog(page).getByRole('button', { name: 'عكس الترتيب' }).click();
    await expect(order(page).nth(0)).toContainText('John Doe');
    await sendDialog(page).getByRole('button', { name: 'إرسال إلى December-Paypal12' }).click();
    await expect(toast(page, 'أُرسلت 3 معاملات إلى December-Paypal12')).toBeVisible();

    // sent ones carry «في الدفتر», and «لم تُرسل إلى الدفتر» hides them
    await expect(txnRow(page, 'Rachel Levi')).toContainText('في الدفتر');
    await page.getByRole('checkbox', { name: 'لم تُرسل إلى الدفتر' }).check({ force: true });
    await expect(txnRow(page, 'Rachel Levi')).toHaveCount(0);
    await expect(txnRow(page, 'Marta Nowak')).toHaveCount(1);
    await page.getByRole('checkbox', { name: 'لم تُرسل إلى الدفتر' }).uncheck({ force: true });

    // a duplicate is skipped: Emily Carter is in the file already
    await pick(page, 'Emily Carter');
    await pick(page, 'Marta Nowak');
    await page.getByRole('toolbar', { name: 'إجراءات جماعية' }).getByRole('button', { name: /إرسال إلى Excel/ }).click();
    await expect(sendDialog(page)).toContainText('موجودة أصلاً: 1');
    await expect(order(page)).toHaveCount(1);
    await expect(order(page).nth(0)).toContainText('Marta Nowak');
    await expect(order(page).nth(0)).toContainText('أدخل القيمة بالدولار بعد الإرسال');
    await sendDialog(page).getByRole('button', { name: 'تراجع' }).click();

    // the ledger: the three at the end, in the order sent, numbered on
    await page.goto(`/?theme=${theme}#/ledger`);
    await expect(sheetRows(page)).toHaveCount(30);
    expect(await lastNames(page, 3)).toEqual(['John Doe', 'Rachel Levi', 'Lucas Brown']);
    await expect(sheetRow(page, 'Rachel Levi').locator('td').nth(1)).toHaveText('29');
    await expect(sheetRow(page, 'Rachel Levi')).toContainText('قيد الانتظار');
    const remaining1 = await fig(page, 'المتبقي').textContent();
    expect(remaining1).not.toBe(remaining0);
    await sheetRows(page).last().scrollIntoViewIfNeeded();
    await page.screenshot({ animations: 'disabled', path: `e2e/screenshots/${theme}-57b-ledger.png` });

    // change a status from the row menu
    await sheetRow(page, 'Rachel Levi').getByRole('button', { name: 'إجراءات الحركة' }).click();
    await page.getByRole('menuitem', { name: 'مكتملة' }).click();
    await expect(toast(page, 'الحالة: مكتملة')).toBeVisible();
    await expect(sheetRow(page, 'Rachel Levi')).toContainText('مكتملة');

    // delete a row: confirmed, the sheet renumbers 1..N
    await sheetRow(page, 'John Doe').getByRole('button', { name: 'إجراءات الحركة' }).click();
    await page.getByRole('menuitem', { name: /حذف من الملف/ }).click();
    const del = page.getByRole('dialog', { name: 'حذف الحركة من الملف' });
    await expect(del).toContainText('#28');
    await page.screenshot({ animations: 'disabled', path: `e2e/screenshots/${theme}-57c-ledger-delete.png` });
    await del.getByRole('button', { name: 'حذف من الملف' }).click();
    await expect(toast(page, /حُذف صف واحد من الملف/)).toBeVisible();
    await expect(sheetRows(page)).toHaveCount(29);
    await expect(sheetRow(page, 'Rachel Levi').locator('td').nth(1)).toHaveText('28');
    await expect(fig(page, 'المتبقي')).not.toHaveText(remaining1 ?? '');

    // a payout: «المدفوع» grows by it
    const paid = await fig(page, 'المدفوع').textContent();
    await page.getByRole('button', { name: 'إضافة دفعة' }).click();
    const add = page.getByRole('dialog', { name: 'إضافة دفعة' });
    await add.getByRole('textbox', { name: 'المبلغ' }).fill('100');
    await add.getByRole('textbox', { name: 'طريقة الدفع' }).fill('USDT');
    await page.screenshot({ animations: 'disabled', path: `e2e/screenshots/${theme}-57d-ledger-payout.png` });
    await add.getByRole('button', { name: 'إضافة إلى الملف' }).click();
    await expect(toast(page, /أُضيفت دفعة/)).toBeVisible();
    await expect(sheetRows(page)).toHaveCount(30);
    await expect(sheetRows(page).last()).toContainText('دفعة USDT');
    await expect(fig(page, 'المدفوع')).not.toHaveText(paid ?? '');
    expect(errors).toEqual([]);
  });
}

test('0.7.0 a customer\'s picks go to the customer\'s own ledger, in the order picked', async ({ page }) => {
  await page.goto('/?theme=light#/customers/8');
  const rows = page.locator('main table tbody tr');
  await rows.filter({ hasText: '#8' }).getByRole('checkbox').check({ force: true });
  await rows.filter({ hasText: '#6' }).getByRole('checkbox').check({ force: true });
  await expect(rows.filter({ hasText: '#8' }).locator('[data-pick]')).toHaveText('الترتيب 1');
  await expect(rows.filter({ hasText: '#6' }).locator('[data-pick]')).toHaveText('الترتيب 2');
  // the customer's own ledger is suggested
  await page.keyboard.press('Escape');
  await page.locator('body').press('x');
  await expect(sendDialog(page).getByTestId('ledger-target')).toHaveText('دفتر هشام الزعبي');
  await expect(order(page).nth(0)).toContainText('Noah Bennett');
  await expect(order(page).nth(1)).toContainText('Ethan Brooks');
});

test('0.7.0 the ledger\'s error states', async ({ page }) => {
  // open in Excel: nothing read, a retry
  await page.goto('/?theme=light&ledgerFault=locked#/ledger');
  await expect(page.getByRole('heading', { name: 'الملف مفتوح في Excel' })).toBeVisible();
  await page.screenshot({ animations: 'disabled', path: 'e2e/screenshots/light-57e-ledger-locked.png' });
  await page.evaluate(() => (window as unknown as { __ppfeezMock: { setLedgerFault: (f: string | null) => void } }).__ppfeezMock.setLedgerFault(null));
  await page.getByRole('button', { name: 'أعد المحاولة' }).click();
  await expect(sheetRows(page)).toHaveCount(27);

  // not a ledger
  await page.goto('/?theme=light&ledgerFault=layout#/ledger');
  await expect(page.getByRole('heading', { name: 'لا أستطيع قراءة هذا الملف كدفتر' })).toBeVisible();

  // moved away
  await page.goto('/?theme=light&ledgerFault=missing#/ledger');
  await expect(page.getByRole('heading', { name: 'الملف غير موجود في مكانه' })).toBeVisible();

  // the sheet is full: the send says so and offers the way out
  await page.goto('/?theme=light&ledgerFault=full#/transactions');
  await txnRow(page, 'Lucas Brown').getByRole('checkbox').check({ force: true });
  await page.getByRole('toolbar', { name: 'إجراءات جماعية' }).getByRole('button', { name: /إرسال إلى Excel/ }).click();
  await sendDialog(page).getByRole('button', { name: 'إرسال إلى December-Paypal12' }).click();
  await expect(sendDialog(page).getByRole('alert')).toContainText('ممتلئة');
  await expect(sendDialog(page).getByRole('button', { name: 'ترقية الملف' })).toBeVisible();
  await page.screenshot({ animations: 'disabled', path: 'e2e/screenshots/light-57f-ledger-full.png' });
  await sendDialog(page).getByRole('button', { name: 'ملف جديد برصيد مرحّل' }).click();
  await expect(page.getByRole('dialog', { name: /ملف جديد/ })).toBeVisible();

  // changed in Excel behind our back: the page re-reads it and says so, nothing written
  await page.goto('/?theme=light&ledgerFault=changed#/ledger');
  await expect(sheetRows(page)).toHaveCount(27);
  const liam = sheetRows(page).filter({ has: page.getByRole('rowheader', { name: '4', exact: true }) });
  await liam.getByRole('button', { name: 'إجراءات الحركة' }).click();
  await page.getByRole('menuitem', { name: 'مكتملة' }).click();
  await expect(toast(page, 'الملف تغيّر في Excel — حُدّثت الصفحة')).toBeVisible();
  await expect(sheetRows(page)).toHaveCount(28);
  await expect(sheetRow(page, 'Grace Hill')).toHaveCount(1);
  await expect(liam).toContainText('قيد الانتظار');

  // no ledger yet
  await page.goto('/?theme=light&ledger=none#/ledger');
  await expect(page.getByRole('button', { name: 'ربط ملفي الموجود…' })).toBeVisible();
  await page.getByRole('button', { name: 'ربط ملفي الموجود…' }).click();
  await expect(sheetRows(page)).toHaveCount(2);
});

test('0.7.0 pick, send and edit the ledger with the keyboard only', async ({ page }) => {
  const errors: string[] = [];
  page.on('pageerror', (e) => errors.push(e.message));
  await page.goto('/?theme=dark#/transactions');
  await expect(inbox(page).locator('tbody tr[data-key]').first()).toBeVisible();

  // into the table, two rows picked with Space, X opens the dialog, Enter on the send button
  await page.keyboard.press('Tab');
  await page.keyboard.press('Enter');
  await expect.poll(() => page.evaluate(() => !!document.activeElement?.closest('table[aria-label="الوارد"]'))).toBe(true);
  await txnRow(page, 'Rachel Levi').focus();
  await page.keyboard.press('Space');
  await page.keyboard.press('ArrowUp');
  await page.keyboard.press('Space');
  await expect(txnRow(page, 'Rachel Levi').locator('[data-pick]')).toHaveText('الترتيب 1');
  await expect(txnRow(page, 'Lucas Brown').locator('[data-pick]')).toHaveText('الترتيب 2');
  await page.keyboard.press('x');
  await expect(order(page)).toHaveCount(2);
  await expect(order(page).nth(0)).toContainText('Rachel Levi');
  const send = sendDialog(page).getByRole('button', { name: 'إرسال إلى December-Paypal12' });
  for (let i = 0; i < 30 && !(await send.evaluate((el) => el === document.activeElement)); i++) await page.keyboard.press('Tab');
  await expect(send).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(toast(page, 'أُرسلت معاملتان إلى December-Paypal12')).toBeVisible();

  // G L to the ledger; the last row: F2 edits, Delete deletes
  await page.locator('body').press('Escape');
  await page.keyboard.press('g');
  await page.keyboard.press('l');
  await expect(page).toHaveURL(/#\/ledger/);
  await expect(sheetRows(page)).toHaveCount(29);
  await sheetRows(page).last().focus();
  await page.keyboard.press('F2');
  const edit = page.getByRole('dialog', { name: 'تعديل الحركة #29' });
  await expect(edit).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(edit).toHaveCount(0);
  await sheetRows(page).last().focus();
  await page.keyboard.press('Delete');
  const del = page.getByRole('dialog', { name: 'حذف الحركة من الملف' });
  await expect(del).toContainText('Lucas Brown');
  for (let i = 0; i < 10 && !(await del.getByRole('button', { name: 'حذف من الملف' }).evaluate((el) => el === document.activeElement)); i++) await page.keyboard.press('Tab');
  await page.keyboard.press('Enter');
  await expect(sheetRows(page)).toHaveCount(28);
  expect(await lastNames(page, 1)).toEqual(['Rachel Levi']);
  expect(errors).toEqual([]);
});
