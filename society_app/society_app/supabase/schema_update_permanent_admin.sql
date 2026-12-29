-- ============================================================================
--  UPDATE: makes 9849532404 a permanent administrator on a Supabase project that
--  already has the older schema.sql. Run once: SQL Editor > New query > Run.
--  (Do NOT run this if you ran the NEW schema.sql - it already includes this.)
-- ============================================================================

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
