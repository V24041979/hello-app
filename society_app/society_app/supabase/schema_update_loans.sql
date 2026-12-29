-- ============================================================================
--  UPDATE: adds the LOANS feature to a Supabase project that already has the
--  original schema.sql. Run once in  SQL Editor > New query > Run.
--  (Safe to run again - nothing is duplicated. Do NOT run this if you ran the
--   NEW schema.sql, which already includes loans.)
-- ============================================================================

-- ---------- LOANS (members borrowing from the society) -------------------------
create table if not exists loans (
  id uuid primary key default gen_random_uuid(),
  loan_no text not null unique,
  member_id uuid not null references members(id) on delete restrict,   -- accounts are protected
  loan_date date not null,
  principal numeric not null check (principal > 0),
  interest_rate numeric not null check (interest_rate >= 0),
  rate_period text default 'Per Year' check (rate_period in ('Per Year','Per Month')),
  interest_type text default 'Simple' check (interest_type in ('Simple','Compound')),
  tenure_months integer,
  due_date date not null,
  overdue_interest boolean default true,
  purpose text, guarantor text, disbursed_mode text, disbursed_ref text, remarks text,
  created_at timestamptz default now(), updated_at timestamptz
);

create table if not exists loan_repayments (
  id uuid primary key default gen_random_uuid(),
  loan_id uuid not null references loans(id) on delete cascade,
  receipt_no text not null unique,
  payment_date date not null,
  amount numeric not null check (amount > 0),
  mode text, reference_no text, remarks text, received_by text,
  created_at timestamptz default now(), updated_at timestamptz
);
create index if not exists idx_loans_member on loans(member_id);
create index if not exists idx_loanrep_loan on loan_repayments(loan_id);

alter table loans            enable row level security;
alter table loan_repayments  enable row level security;

drop policy if exists "admin all" on loans;
create policy "admin all" on loans for all to authenticated using (is_admin()) with check (is_admin());
drop policy if exists "admin all" on loan_repayments;
create policy "admin all" on loan_repayments for all to authenticated using (is_admin()) with check (is_admin());

-- members can only READ their own loans and the repayments of those loans
drop policy if exists "loans own" on loans;
create policy "loans own" on loans for select to authenticated using (member_id = my_member_id());
drop policy if exists "loanrep own" on loan_repayments;
create policy "loanrep own" on loan_repayments for select to authenticated
  using (exists (select 1 from loans l where l.id = loan_id and l.member_id = my_member_id()));
