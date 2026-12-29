-- ============================================================================
--  YTCCM Society App  -  Supabase / PostgreSQL schema
--  Run this whole file in:  Supabase Dashboard > SQL Editor > New query > Run
--  Table and column names are IDENTICAL to the browser-storage version,
--  so the screens need no change.
-- ============================================================================

create extension if not exists "pgcrypto";

-- ---------- 1. TABLES ----------------------------------------------------------

create table if not exists society_settings (
  id text primary key default 'main',
  society_name text not null,
  reg_no text, address text, phone text, email text,
  default_monthly_subscription numeric default 100,
  member_prefix text default 'YTCCMS',
  receipt_prefix text default 'RCT',
  updated_at timestamptz default now()
);
insert into society_settings (id, society_name, reg_no, address, phone)
values ('main','YESU THIRUHRUDAYA CATHOLIC CHRISTIAN MINORITY SOCIETY','1235 of 2023',
        'H.No: 1-9, Bachupally Village, Kandukur Mandal, Rangareddy Dist. PIN 501359','9030268714')
on conflict (id) do nothing;

create table if not exists admins (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid unique references auth.users(id) on delete set null,
  name text not null,
  designation text,
  mobile text not null unique check (mobile ~ '^[6-9][0-9]{9}$'),
  email text,
  is_active boolean default true,
  show_in_contacts boolean default true,
  must_change_password boolean default false,
  is_permanent boolean default false,
  photo_url text,
  created_at timestamptz default now(), updated_at timestamptz
);

create table if not exists members (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid unique references auth.users(id) on delete set null,
  member_no text not null unique,
  name text not null,
  father_spouse_name text,
  gender text check (gender in ('Male','Female','Other')),
  dob date,
  marital_status text,
  blood_group text,
  occupation text,
  mobile text not null unique check (mobile ~ '^[6-9][0-9]{9}$'),
  alt_mobile text,
  email text,
  address text,
  emergency_contact_name text,
  emergency_contact_phone text,
  joined_on date,
  membership_type text default 'Ordinary',
  monthly_subscription numeric default 100,
  status text default 'Active' check (status in ('Active','Inactive','Suspended')),
  remarks text,
  photo_url text,                       -- public URL from Storage bucket 'member-photos'
  must_change_password boolean default false,
  created_at timestamptz default now(), updated_at timestamptz
);

create table if not exists family_members (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references members(id) on delete cascade,
  name text not null, relation text, gender text, dob date,
  marital_status text, blood_group text, occupation text, mobile text, remarks text,
  created_at timestamptz default now(), updated_at timestamptz
);

create table if not exists subscriptions (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references members(id) on delete cascade,
  period text not null,                 -- 'YYYY-MM'
  description text,
  amount numeric not null check (amount > 0),
  due_date date,
  created_at timestamptz default now(), updated_at timestamptz
);

create table if not exists payments (
  id uuid primary key default gen_random_uuid(),
  receipt_no text not null unique,
  member_id uuid not null references members(id) on delete restrict,   -- accounts are protected
  subscription_id uuid references subscriptions(id) on delete restrict,
  purpose text, amount numeric not null check (amount > 0),
  payment_date date not null, mode text, reference_no text, remarks text, received_by text,
  created_at timestamptz default now(), updated_at timestamptz
);

create table if not exists announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null, category text, priority text default 'Normal',
  message text, publish_date date, expiry_date date, pinned boolean default false, created_by text,
  created_at timestamptz default now(), updated_at timestamptz
);

create table if not exists meetings (
  id uuid primary key default gen_random_uuid(),
  title text not null, meeting_type text, meeting_date date not null, meeting_time time,
  venue text, agenda text, minutes text, status text default 'Scheduled',
  created_at timestamptz default now(), updated_at timestamptz
);

create table if not exists meeting_attendance (
  id uuid primary key default gen_random_uuid(),
  meeting_id uuid not null references meetings(id) on delete cascade,
  member_id uuid not null references members(id) on delete cascade,
  created_at timestamptz default now(),
  unique (meeting_id, member_id)
);

create table if not exists documents (
  id uuid primary key default gen_random_uuid(),
  title text not null, category text, description text,
  file_name text, file_url text,        -- Storage URL or external link
  uploaded_on date,
  created_at timestamptz default now(), updated_at timestamptz
);

create table if not exists messages (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references members(id) on delete cascade,
  subject text not null, message text not null,
  status text default 'New', reply text, replied_by text, replied_at timestamptz,
  created_at timestamptz default now(), updated_at timestamptz
);

create index if not exists idx_family_member on family_members(member_id);
create index if not exists idx_subs_member on subscriptions(member_id);
create index if not exists idx_pay_member on payments(member_id);
create index if not exists idx_pay_date on payments(payment_date);

-- ---------- PERMANENT ADMINISTRATOR ---------------------------------------------
-- 9849532404 is a permanent admin: it cannot be deleted, deactivated or have its mobile changed.
alter table admins add column if not exists is_permanent boolean default false;

create or replace function protect_permanent_admin() returns trigger
language plpgsql as $$
begin
  if tg_op = 'DELETE' then
    if old.is_permanent then raise exception 'This is a permanent administrator account and cannot be deleted.'; end if;
    return old;
  end if;
  if old.is_permanent and (new.is_active is distinct from true or new.is_permanent is distinct from true or new.mobile <> old.mobile) then
    raise exception 'This is a permanent administrator account. It cannot be deactivated or have its mobile number changed.';
  end if;
  return new;
end $$;
drop trigger if exists trg_protect_permanent_admin on admins;
create trigger trg_protect_permanent_admin before update or delete on admins for each row execute function protect_permanent_admin();

-- the row is created here; its LOGIN (password) is created from inside the app:
-- Admin portal > Reports and Exports > Settings, Admins & Backup > Edit "Administrator" > set a password > Save
insert into admins (name, designation, mobile, is_active, show_in_contacts, is_permanent, must_change_password)
values ('Administrator', 'Admin', '9849532404', true, true, true, true)
on conflict (mobile) do update set is_permanent = true, is_active = true;

-- ---------- 2. HELPER FUNCTIONS FOR SECURITY -----------------------------------

create or replace function is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from admins where auth_user_id = auth.uid() and is_active);
$$;

create or replace function my_member_id() returns uuid
language sql stable security definer set search_path = public as $$
  select id from members where auth_user_id = auth.uid() and status = 'Active';
$$;

-- members may edit only their own "safe" columns; admins can edit everything.
-- (Server-side changes - the SQL Editor and the manage-user function - have no signed-in user, so they are not restricted.)
create or replace function protect_member_columns() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not is_admin() then
    new.member_no := old.member_no;  new.name := old.name;  new.father_spouse_name := old.father_spouse_name;
    new.mobile := old.mobile;        new.status := old.status; new.membership_type := old.membership_type;
    new.monthly_subscription := old.monthly_subscription; new.joined_on := old.joined_on;
    new.remarks := old.remarks;      new.auth_user_id := old.auth_user_id;
  end if;
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists trg_protect_member on members;
create trigger trg_protect_member before update on members for each row execute function protect_member_columns();

-- ---------- 3. ROW LEVEL SECURITY ----------------------------------------------

alter table society_settings  enable row level security;
alter table admins            enable row level security;
alter table members           enable row level security;
alter table family_members    enable row level security;
alter table subscriptions     enable row level security;
alter table payments          enable row level security;
alter table announcements     enable row level security;
alter table meetings          enable row level security;
alter table meeting_attendance enable row level security;
alter table documents         enable row level security;
alter table messages          enable row level security;

-- admins can do everything on every table
do $$
declare t text;
begin
  foreach t in array array['society_settings','admins','members','family_members','subscriptions','payments',
                           'announcements','meetings','meeting_attendance','documents','messages']
  loop
    execute format('drop policy if exists "admin all" on %I', t);
    execute format('create policy "admin all" on %I for all to authenticated using (is_admin()) with check (is_admin())', t);
  end loop;
end $$;

-- society info is public (shown on the login page)
drop policy if exists "settings read" on society_settings;
create policy "settings read" on society_settings for select to anon, authenticated using (true);

-- members
drop policy if exists "member read own" on members;
create policy "member read own" on members for select to authenticated using (auth_user_id = auth.uid());
drop policy if exists "member update own" on members;
create policy "member update own" on members for update to authenticated using (auth_user_id = auth.uid()) with check (auth_user_id = auth.uid());

-- family: members manage their own family
drop policy if exists "family own" on family_members;
create policy "family own" on family_members for all to authenticated using (member_id = my_member_id()) with check (member_id = my_member_id());

-- subscriptions / payments / attendance: members read their own
drop policy if exists "subs own" on subscriptions;
create policy "subs own" on subscriptions for select to authenticated using (member_id = my_member_id());
drop policy if exists "pay own" on payments;
create policy "pay own" on payments for select to authenticated using (member_id = my_member_id());
drop policy if exists "att own" on meeting_attendance;
create policy "att own" on meeting_attendance for select to authenticated using (member_id = my_member_id());

-- announcements, meetings, documents: every logged-in member can read
drop policy if exists "ann read" on announcements;
create policy "ann read" on announcements for select to authenticated using (my_member_id() is not null);
drop policy if exists "meet read" on meetings;
create policy "meet read" on meetings for select to authenticated using (my_member_id() is not null);
drop policy if exists "doc read" on documents;
create policy "doc read" on documents for select to authenticated using (my_member_id() is not null);

-- contact list: members can see active office bearers
drop policy if exists "admins contacts" on admins;
create policy "admins contacts" on admins for select to authenticated using (is_active and show_in_contacts and my_member_id() is not null);

-- messages: members create/read their own
drop policy if exists "msg own read" on messages;
create policy "msg own read" on messages for select to authenticated using (member_id = my_member_id());
drop policy if exists "msg own insert" on messages;
create policy "msg own insert" on messages for insert to authenticated with check (member_id = my_member_id() and status = 'New');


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

-- ---------- LOGIN ACCOUNTS (permanent administrator only) ----------------------
-- Photos for admins and a guarantor link on loans
alter table admins add column if not exists photo_url text;
alter table loans  add column if not exists guarantor_member_id uuid references members(id) on delete set null;

create or replace function is_permanent_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from admins where auth_user_id = auth.uid() and is_permanent and is_active);
$$;

-- One row per member / admin: login mobile + the DEFAULT or TEMPORARY password that was issued.
-- A password the person chose themselves is never stored here (Supabase keeps only a hash);
-- it is cleared automatically the moment they change it (see the trigger below).
create table if not exists login_accounts (
  id uuid primary key default gen_random_uuid(),
  role text not null check (role in ('admin','member')),
  person_id uuid not null,
  name text,
  mobile text not null,
  login_created boolean default false,
  temp_password text,
  password_status text default 'unknown' check (password_status in ('default','temporary','changed','unknown')),
  created_at timestamptz default now(), updated_at timestamptz,
  unique (role, person_id)
);
alter table login_accounts enable row level security;
drop policy if exists "permanent admin only" on login_accounts;
create policy "permanent admin only" on login_accounts for all to authenticated
  using (is_permanent_admin()) with check (is_permanent_admin());

create or replace function sync_login_account() returns trigger
language plpgsql security definer set search_path = public as $$
declare r text := case tg_table_name when 'admins' then 'admin' else 'member' end;
begin
  if tg_op = 'DELETE' then
    delete from login_accounts where role = r and person_id = old.id;
    return old;
  end if;
  insert into login_accounts (role, person_id, name, mobile, login_created, password_status)
  values (r, new.id, new.name, new.mobile, new.auth_user_id is not null, 'unknown')
  on conflict (role, person_id) do update
    set name = excluded.name, mobile = excluded.mobile, login_created = (new.auth_user_id is not null), updated_at = now();
  -- the person has just set their own password -> forget the issued one
  if tg_op = 'UPDATE' and old.must_change_password is true and new.must_change_password is not true then
    update login_accounts set temp_password = null, password_status = 'changed', updated_at = now() where role = r and person_id = new.id;
  end if;
  return new;
end $$;
drop trigger if exists trg_sync_login_members on members;
create trigger trg_sync_login_members after insert or update or delete on members for each row execute function sync_login_account();
drop trigger if exists trg_sync_login_admins on admins;
create trigger trg_sync_login_admins after insert or update or delete on admins for each row execute function sync_login_account();

insert into login_accounts (role, person_id, name, mobile, login_created)
  select 'admin', id, name, mobile, auth_user_id is not null from admins on conflict (role, person_id) do nothing;
insert into login_accounts (role, person_id, name, mobile, login_created)
  select 'member', id, name, mobile, auth_user_id is not null from members on conflict (role, person_id) do nothing;

-- Connects every Supabase login (Authentication > Users) to the admin / member with the same mobile number.
-- The login e-mail must be  <mobile>@ytccms.app.  Run it from the app (Login Accounts > Link Supabase logins)
-- or here:  select link_logins();   (when run in the SQL Editor it is allowed for the project owner)
create or replace function link_logins() returns jsonb
language plpgsql security definer set search_path = public, auth as $$
declare a int; m int;
begin
  if auth.uid() is not null and not is_permanent_admin() then raise exception 'Only the permanent administrator can do this'; end if;
  update admins  x set auth_user_id = u.id from auth.users u where u.email = x.mobile || '@ytccms.app' and x.auth_user_id is null;
  get diagnostics a = row_count;
  update members x set auth_user_id = u.id from auth.users u where u.email = x.mobile || '@ytccms.app' and x.auth_user_id is null;
  get diagnostics m = row_count;
  return jsonb_build_object('admins', a, 'members', m);
end $$;
revoke all on function link_logins() from public, anon;
grant execute on function link_logins() to authenticated;

-- ---------- 4. STORAGE BUCKETS ---------------------------------------------------
insert into storage.buckets (id, name, public) values ('member-photos','member-photos', true) on conflict (id) do nothing;
insert into storage.buckets (id, name, public) values ('society-documents','society-documents', true) on conflict (id) do nothing;

drop policy if exists "photos read" on storage.objects;
create policy "photos read" on storage.objects for select using (bucket_id in ('member-photos','society-documents'));
drop policy if exists "photos write" on storage.objects;
create policy "photos write" on storage.objects for insert to authenticated
  with check (bucket_id = 'member-photos' or (bucket_id = 'society-documents' and is_admin()));
drop policy if exists "photos update" on storage.objects;
create policy "photos update" on storage.objects for update to authenticated
  using (bucket_id = 'member-photos' or (bucket_id = 'society-documents' and is_admin()));
