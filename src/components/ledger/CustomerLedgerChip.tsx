import { useState } from 'react';
import { Link } from 'react-router';
import { Button as RacButton } from 'react-aria-components';
import { BookOpenText } from 'lucide-react';
import type { Customer } from '@/lib/contract';
import { MenuTrigger, Menu, MenuItem, MenuPopover } from '@/components/ui/Menu';
import { cx } from '@/components/ui/cx';
import { NewLedgerDialog, ledgerTitle, useLedgerFiles, useLinkLedger } from './LedgerFiles';

const chip = 'inline-flex h-8 max-w-[220px] shrink-0 items-center gap-1.5 rounded-full border px-3 text-[12.5px] outline-none focus-visible:outline-2 focus-visible:outline-focus data-[focus-visible]:outline-2 data-[focus-visible]:outline-focus hover:bg-raised data-[hovered]:bg-raised';

/**
 * «دفتر Excel» on the customer page (plan §7.2): a link to this customer's ledger workbook, or a way to
 * make or link one. Next to the customer's statement file, which stays as it is (ق2).
 */
export function CustomerLedgerChip({ customer }: { customer: Customer }) {
  const files = useLedgerFiles();
  const { link, dialog } = useLinkLedger();
  const [making, setMaking] = useState(false);
  if (!files.data) return null;
  const mine = files.data.find((f) => f.customer?.id === customer.id);
  if (mine) {
    return (
      <Link to={`/ledger?file=${mine.id}`} className={cx(chip, 'border-line')} aria-label={`دفتر Excel للعميل: ${ledgerTitle(mine)}`} title={mine.path}>
        <BookOpenText className="size-4 shrink-0 text-fg-3" strokeWidth={1.6} />
        <span className="text-fg-2">الدفتر</span>
        {/* the workbook's name gives way first when the header is narrow; it stays in the accessible name */}
        <span className="text-fg-3 @max-[1100px]:hidden">·</span><span className="truncate text-fg @max-[1100px]:hidden">{ledgerTitle(mine)}</span>
      </Link>
    );
  }
  return (
    <>
      <MenuTrigger>
        <RacButton aria-label="دفتر Excel للعميل: لا دفتر" className={cx(chip, 'cursor-default border-dashed border-line-strong')}>
          <BookOpenText className="size-4 text-fg-3" strokeWidth={1.6} /><span className="text-fg-2">دفتر Excel</span>
        </RacButton>
        <MenuPopover className="w-64">
          <Menu aria-label="دفتر Excel للعميل" onAction={(k) => (k === 'new' ? setMaking(true) : void link(customer.id))}>
            <MenuItem id="new">إنشاء دفتر لهذا العميل…</MenuItem>
            <MenuItem id="link">ربط دفتر موجود…</MenuItem>
          </Menu>
        </MenuPopover>
      </MenuTrigger>
      {making && <NewLedgerDialog customerId={customer.id} onClose={() => setMaking(false)} />}
      {dialog}
    </>
  );
}
