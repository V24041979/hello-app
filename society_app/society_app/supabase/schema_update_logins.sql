-- ============================================================================
--  UPDATE (v5): Login Accounts table + "link logins" function, admin photo,
--  loan guarantor link.   Run once: SQL Editor > New query > paste > Run.
--  Safe to run again.  (Skip it if you ran the NEW schema.sql - it is included.)
--  Needs is_admin() / my_member_id() / the admins + members + loans tables.
-- ============================================================================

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

-- ---------- FIX: server-side changes (manage-user function, SQL Editor) must be allowed to connect a member's login ----------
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

-- ---- Run this NOW to connect the logins you already created in Authentication > Users: ----
select link_logins();
