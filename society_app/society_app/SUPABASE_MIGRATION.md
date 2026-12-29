# Moving from Browser Storage to Supabase

The app was written so that **only one file (`js/db.js`) knows where data is stored**.
Moving to Supabase = switching `storage` in `js/config.js` (the Supabase version is `js/supabase-adapter.js`). No screen code changes.
Table and column names are already identical to the Supabase schema.

| Browser storage table | Supabase table | What it holds |
|---|---|---|
| `society_settings` | `society_settings` | Society name, reg. no, address, defaults |
| `admins` | `admins` | Office bearers / admin accounts |
| `members` | `members` | Member profile (+ `photo_url`) |
| `family_members` | `family_members` | Family of each member (`member_id`) |
| `subscriptions` | `subscriptions` | Dues raised per member per month |
| `payments` | `payments` | Receipts (may point to a subscription) |
| `loans` | `loans` | Money lent to members, with interest rate and due date |
| `loan_repayments` | `loan_repayments` | Repayments received against each loan |
| `fund_entries` | `fund_entries` | Income / expense / transfer entries typed by the admin |
| `fund_publications` | `fund_publications` | Fund statements published to members (members read only this) |
| `announcements` | `announcements` | Notices for members |
| `meetings` | `meetings` | Meeting schedule, agenda, minutes |
| `meeting_attendance` | `meeting_attendance` | Which member attended which meeting |
| `documents` | `documents` | Shared documents (file or link) |
| `messages` | `messages` | "Contact Administrators" messages and replies |

Passwords are **not** stored in these tables on Supabase. They live in Supabase Auth.
Each person logs in with `<mobile>@ytccms.app` as a hidden e-mail ID, so members still only type their mobile number and password.

---

## Step 1 - Create the Supabase project
1. Go to <https://supabase.com> > **New project**. Choose the nearest region (Mumbai / `ap-south-1`).
2. Save the database password somewhere safe.
3. **Project Settings > API**: copy the **Project URL** and the **anon public key**.
   Never put the `service_role` key in any HTML or JS file.

## Step 2 - Create the tables, security rules and storage
1. Supabase Dashboard > **SQL Editor > New query**.
2. Paste the full contents of `supabase/schema.sql` and click **Run**.

This creates all 15 tables, the Row Level Security rules and two storage buckets.
The rules work like this:

- Admins can do everything.
- A member can read only their own profile, subscriptions, payments and attendance.
- A member can add, change and delete their own family members.
- A member can edit only safe profile fields. A database trigger blocks changes to name, mobile, status and fees.
- Members can read announcements, meetings and documents, and can send messages.

> If you ran an older `schema.sql` earlier (before Loans existed), run `supabase/schema_update_loans.sql` once to add the loan tables, and `supabase/schema_update_funds_upi.sql` once for the UPI settings and Funds & Accounts.

## Step 3 - Deploy the user-management function
Supabase Auth users can only be created with the secret key, so this is done by a small server-side function.
Install the Supabase CLI (<https://supabase.com/docs/guides/cli>), then run these commands in the `society_app` folder:

```bash
supabase login
supabase link --project-ref YOUR-PROJECT-REF
supabase functions deploy manage-user
```

You can also paste `supabase/functions/manage-user/index.ts` into **Dashboard > Edge Functions > Create function** (name: `manage-user`).
The function already has access to `SUPABASE_URL`, `SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY`.

## Step 4 - Turn off e-mail confirmation
**Authentication > Providers > Email**: switch **off** "Confirm email".
The function creates the users with the e-mail already confirmed, but this setting avoids surprises.
Set the minimum password length to 6.

## Step 5 - Create the first admin (one time)
1. **Authentication > Users > Add user > Create new user**
   - Email: `9030268714@ytccms.app` (use the admin's mobile number)
   - Password: choose a strong one, and tick **Auto Confirm User**.
2. Copy the new user's **UID**.
3. In the SQL Editor run this, with your UID:

```sql
insert into admins (auth_user_id, name, designation, mobile, is_active, show_in_contacts)
values ('PASTE-THE-UID-HERE', 'Society Administrator', 'Secretary', '9030268714', true, true);
```

The permanent admin **9849532404** is created by `schema.sql`; create its login in Authentication > Users and run `select link_logins();` (see Part E of `SUPABASE_BEGINNER_GUIDE.md`).
After this, further admins and all members are created from inside the app.
The app calls the function automatically when you add a member or reset a password.

## Step 6 - Copy your existing data (only if you already entered data)
1. In the old app go to **Reports and Exports > Settings, Admins & Backup > Download Backup**.
2. Fill in `supabaseUrl` and `supabaseKey` in `js/config.js`.
3. Open `supabase/migrate.html` in the browser, sign in as the admin from step 5 and choose the backup file.
4. Set a temporary password and click **Start migration**. It copies all rows with the same IDs, so every relation stays intact.
   Photos and uploaded documents are moved to Storage. Every member gets the temporary password and is asked to change it at first login.

Old passwords cannot be copied because they are stored as one-way hashes.

## Step 7 - Switch the app to Supabase
Open `js/config.js` and change `storage: 'local'` to `storage: 'supabase'`, with your URL and key filled in. Nothing else needs editing.

Also increase the cache version in `sw.js` (for example `ytccms-v3` to `ytccms-v4`) so phones pick up the new files.
Then host the folder (see `DEPLOYMENT_GUIDE.md`), open it, and log in.

---

## Interface that both adapters implement
If you want to check or change the adapter, this is the full contract the screens rely on:

```
DB.init()
DB.list(table, {equalityFilter})   DB.get(table, id)
DB.insert(table, row)              DB.update(table, id, patch)
DB.remove(table, id)               DB.removeWhere(table, {equalityFilter})
DB.settings.get() / save(patch)
DB.auth.login(role, mobile, password)   DB.auth.restore()   DB.auth.logout()
DB.auth.setPassword(role, id, pw)       DB.auth.changePassword(role, id, old, new)
DB.name  ('local' | 'supabase')   DB.uuid()
```

## Hosting so members can use it on their phones
- With browser storage, **each phone has its own separate, empty database**. Hosting the files is only useful after you move to Supabase.
- After the move, any free static host works: Netlify Drop (drag the folder), GitHub Pages, Cloudflare Pages or Vercel. HTTPS is required for "Install app" and offline support.
- Members open the link on their phone and use **Add to Home screen**. It then behaves like an app.

## Good practice after moving
- Turn on daily backups (Supabase Pro) or export tables to CSV monthly from **Table Editor**.
- Keep the `anon` key in the app. It is safe because Row Level Security protects the data.
- Do not delete the admin row you are using to log in.
- If you change a member's mobile number, also use **Reset Password** once. This updates the hidden login e-mail.
- The free tier (500 MB database, 1 GB file storage) is plenty for 100 to 200 members.
