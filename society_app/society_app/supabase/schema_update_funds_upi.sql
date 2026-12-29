-- ============================================================================
--  UPDATE: adds UPI details, opening balances, Funds & Accounts to a Supabase
--  project that already has an older schema.sql.
--  Run once: SQL Editor > New query > paste > Run. Safe to run again.
--  (Do NOT run this if you ran the NEW schema.sql - it already includes it.)
--  Needs the helper functions is_admin() and my_member_id() from schema.sql.
-- ============================================================================

-- ---------- UPI DETAILS, OPENING BALANCES, FUNDS & ACCOUNTS ---------------------
alter table society_settings
  add column if not exists upi_id text default '9030268714@ybl',
  add column if not exists upi_name text default 'YTCCM Society',
  add column if not exists upi_qr_url text,
  add column if not exists opening_cash numeric default 0,
  add column if not exists opening_bank numeric default 0,
  add column if not exists opening_date date;
update society_settings set upi_id = coalesce(upi_id, '9030268714@ybl'), upi_name = coalesce(upi_name, 'YTCCM Society');

-- income / expense / transfer entries typed in by the admin (admins only)
create table if not exists fund_entries (
  id uuid primary key default gen_random_uuid(),
  entry_date date not null,
  entry_type text not null check (entry_type in ('Income','Expense','Transfer')),
  category text not null,
  fund_name text default 'General',
  account text default 'Cash',
  amount numeric not null check (amount > 0),
  title text, reference_no text, remarks text,
  show_members boolean default true,
  created_by text,
  created_at timestamptz default now(), updated_at timestamptz
);
create index if not exists idx_fundentries_date on fund_entries(entry_date);

-- statements the admin has PUBLISHED. Members can read ONLY this table, never the raw accounts.
create table if not exists fund_publications (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  as_on date,
  period_from date, period_to date,
  note text,
  data jsonb not null,
  published_by text,
  created_at timestamptz default now(), updated_at timestamptz
);

alter table fund_entries      enable row level security;
alter table fund_publications enable row level security;

drop policy if exists "admin all" on fund_entries;
create policy "admin all" on fund_entries for all to authenticated using (is_admin()) with check (is_admin());
drop policy if exists "admin all" on fund_publications;
create policy "admin all" on fund_publications for all to authenticated using (is_admin()) with check (is_admin());
drop policy if exists "fundpub read" on fund_publications;
create policy "fundpub read" on fund_publications for select to authenticated using (my_member_id() is not null);
