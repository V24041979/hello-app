# Supabase for Beginners: Set Up and Share the Society App

This guide assumes you have never used Supabase. Allow about 60 to 90 minutes the first time.
Supabase changes its screens now and then, so a button name may differ slightly. The order of the steps stays the same.

**What you are building**

```
Members' phones  ->  your app (hosted on Netlify)  ->  Supabase (database + logins + file storage)
```

- **Supabase** keeps the data: members, payments and so on. It also handles logins.
- **Netlify** (or similar) hosts the app files so members can open them with a web link.
- The free plans of both are enough for 100 to 200 members.

**You need:** a personal email address (not your company one), the `society_app` folder unzipped on a computer, and Notepad.

---

## PART A - Create your Supabase account and project

1. Open <https://supabase.com> and click **Start your project**.
2. Choose **Continue with GitHub** or **Sign up with email**. Use your personal email and confirm it.
3. Click **New project** (create an Organization first if asked: name it "Society", type Personal, plan Free).
4. Fill in:
   - **Name:** `ytccm-society`
   - **Database password:** click *Generate a password*, then **copy it into Notepad and save the file**. You rarely need it, but you cannot see it again.
   - **Region:** `South Asia (Mumbai)`
   - **Plan:** Free
5. Click **Create new project** and wait about 2 minutes until the dashboard opens.

## PART B - Create the tables (the database structure)

You do not create the 16 tables by hand. One file does it.

1. In the left menu click **SQL Editor**, then **New query**.
2. Open `society_app/supabase/schema.sql` in Notepad. Press **Ctrl+A**, then **Ctrl+C**.
3. Paste it into the Supabase editor (**Ctrl+V**) and click **Run** (bottom right).
4. You should see *Success. No rows returned*. If you see a red error, copy the error text and send it to me.
5. Check it worked: click **Table Editor** in the left menu. You should see these 11 tables:
   `society_settings, admins, members, family_members, subscriptions, payments, loans, loan_repayments, fund_entries, fund_publications, login_accounts, announcements, meetings, meeting_attendance, documents, messages` (16 tables).
   Click `society_settings`. It should have one row with the society name.
6. Click **Storage** in the left menu. You should see two buckets: `member-photos` and `society-documents`.

You can run `schema.sql` again safely if something fails. It will not duplicate anything.

> **Already ran an older `schema.sql`?** Do not run the big file again. Run the small update files you are missing, one at a time, in the SQL Editor:
> - `supabase/schema_update_loans.sql` adds the two loan tables and their security rules (needed if you ran `schema.sql` before the Loans feature existed).
> - `supabase/schema_update_permanent_admin.sql` makes 9849532404 a permanent administrator.
> - `supabase/schema_update_logins.sql` adds the **Login Accounts** table, the "link logins" function, the admin photo and the loan guarantor link (needed for the Login Accounts tab, the photo in the ribbon and the Guarantor list). **Run this one, then run it once more any time you are unsure - it is safe.**
> - `supabase/schema_update_funds_upi.sql` adds the UPI settings, opening balances and the Funds & Accounts tables (needed for the Society Funds tab and the UPI payment details).
> Then continue from Part C.

## PART C - Sign-in settings

The app uses the mobile number as a hidden login ID (`9876543210@ytccms.app`). Nobody receives an email, so e-mail confirmation must be off.

1. Left menu: **Authentication**, then **Sign In / Providers** (or **Providers**).
2. Click **Email**.
3. Make sure **Enable Email provider** is ON.
4. Switch **OFF** "Confirm email".
5. Switch **OFF** "Allow new users to sign up" (it may be on the main **Sign In / Providers** page, under *User Signups*). This is important: it stops strangers from creating logins from your public link. Logins you create from the Supabase dashboard or from inside the app still work.
6. Click **Save**.

## PART D - Add the "manage-user" function

This is a small piece of code inside Supabase that lets an admin create logins for members. A browser must never hold the secret key, so this runs on Supabase's side.

1. Left menu: **Edge Functions**, then **Deploy a new function** (or **Create a new function**), then **Via Editor**.
2. **Function name:** `manage-user` (exactly this, lower case with a hyphen).
3. Delete everything in the editor. Open `society_app/supabase/functions/manage-user/index.ts` in Notepad, copy all of it and paste it into the editor.
4. Click **Deploy function**. Wait for the green success message.
5. Leave the "Verify JWT" setting as it is (ON).

## PART E - Create the first administrator logins (one time only)

Only the first admin logins are created by hand. After this, all other admins and all members are created inside your app.

Create **two** logins now. 9849532404 is the **permanent administrator** (it can never be deleted, and it is the only one that sees the **Login Accounts** tab). 9030268714 is the society office admin.

**E1. Create each login in Supabase**
1. Left menu: **Authentication**, then **Users**, then **Add user**, then **Create new user**.
2. **Email:** `9849532404@ytccms.app` (the 10-digit mobile number, then `@ytccms.app`, all lower case, no spaces).
3. **Password:** choose one with at least 6 characters and save it in Notepad.
4. **Tick "Auto Confirm User"**. If you forget this the login will NOT work.
5. Click **Create user**.
6. Repeat for `9030268714@ytccms.app`.

**E2. Connect the logins to the admin records (one SQL)**
1. **SQL Editor**, then **New query**. Paste this and click **Run**:

```sql
insert into admins (name, designation, mobile, is_active, show_in_contacts)
values ('Society Administrator', 'Secretary', '9030268714', true, true)
on conflict (mobile) do nothing;

select link_logins();
```

2. The result should be something like `{"admins": 2, "members": 0}`. That means both logins are now connected. (The record for 9849532404 was already created by `schema.sql`.)
3. If you get "function link_logins() does not exist", run `supabase/schema_update_logins.sql` first and then repeat this step.

You can run `select link_logins();` again at any time. It connects every Supabase login to the member or admin that has the same mobile number.

**E3. Check it works**
Open the app (Part F4) and log in on the **Admin Login** tab with `9849532404` and its password. You should see the Admin portal, your name with a photo circle at the top right, and a **Login Accounts** tab at the bottom of the menu.

## PART F - Connect the app to Supabase

**F1. Get your two values**
1. Left menu: **Project Settings** (gear icon), then **API** (or **API Keys**).
2. Copy the **Project URL**. It looks like `https://abcdxyz.supabase.co`.
3. Copy the **anon public** key. In newer projects it is called the **Publishable key** (starts with `sb_publishable_`). Either works.
4. **Never copy the `service_role` or "secret" key into the app.**

**F2. Put them in the app (one file only)**
1. Open `society_app/js/config.js` in Notepad.
2. Change the three lines so they look like this, with your own values:
```js
const APP_CONFIG = {
  storage: 'supabase',
  supabaseUrl: 'https://abcdxyz.supabase.co',
  supabaseKey: 'your-long-key-here',
  loginDomain: 'ytccms.app'
};
```
3. Save the file. Keep `loginDomain` as it is. You do not need to edit `index.html`.

**F3. Update the version number**
Open `sw.js` and increase the number in the first line by one (for example `ytccms-v3` to `ytccms-v4`). Do this every time you change any file, so phones load the new version.

**F4. Test it on your computer**
1. Double-click `index.html`.
2. **Admin Login** tab: mobile `9849532404` and the password from step E1. The Admin portal should open.
3. Go to **Member Management**, then **Add Member**. Enter a test member with your own mobile number and a password, then **Save**.
4. In Supabase **Table Editor**, open `members`. Your test member should be there. This is where all data now lives.
5. Log out and log in on the **Member Login** tab with the test member's mobile and password. You should see the Member portal.
6. If a login fails, tap **Login help** under the login button. It tells you exactly what is wrong (see the Troubleshooting table below).

If this works, the database is set up correctly. If the page says "Supabase is not configured yet", `config.js` still has the placeholder values.

## PART G - Put the app online

Members need a web link that works on their phones. The full step-by-step guide is in **`DEPLOYMENT_GUIDE.md`**. It covers GitHub Pages (free, recommended) and Netlify (the easiest drag and drop).

Short version for GitHub Pages: create a free GitHub account, make a **public** repository, upload the files listed in the deployment guide, then turn on **Settings, Pages**. You get a link like `https://yourname.github.io/society-app/`.

Before uploading, make sure `js/config.js` has `storage: 'supabase'` (Part F). With `'local'`, every phone would have its own empty database.

## PART H - Give access to the members

**H1. Add the members (admin does this)**

*Option 1 - import many members at once from Excel or CSV (recommended for 100 to 200 members)*
1. Log in to the Admin portal, open **Member Management** and click **Import Excel / CSV**.
2. Click **Download template**, or use `templates/members_import_template.xlsx` from the app folder.
3. Fill one row per member and **delete the two sample rows**. Only **Full Name** and **Mobile** are compulsory. Leave **Member No** and **Password** blank to have them created automatically.
4. Back in the app, choose the file. You see a check of every row first: green = will be added, yellow = skipped (already registered), red = error with the reason.
5. Fix any red rows in your file and choose it again, or import the good rows now. Re-importing the same file is safe, because members already registered are skipped.
6. Click **Import**. When it finishes, click **Download login list (CSV)**. This list has each member's mobile number and temporary password. It cannot be shown again, so save it privately. There is also a **WhatsApp** button per member that opens a ready-made message.

*Option 2 - add one member at a time*
Click **Add Member**, fill in the details and save. The **Mobile No** is the login ID. The member's login is created automatically.

**H2. Send the link (WhatsApp message you can copy)**
> *Dear Member, the YTCCM Society app is now available. Open this link on your phone: https://ytccms.netlify.app*
> *Login with your registered mobile number. Your temporary password is: ______. You will be asked to change it after you log in.*
> *Android: in Chrome, tap the menu (3 dots), then "Install app" / "Add to Home screen".*
> *iPhone: in Safari, tap Share, then "Add to Home Screen".*

**H3. First login for members**
They enter their mobile number and temporary password, then the app asks them to set a new password. After that the app opens like a normal phone app.

**H4. If a member forgets the password**
Admin portal, **Member Management**, **Edit**, enter a new **Reset Password**, **Save**. Tell the member the new password.

## PART I - Looking after it

| Topic | What to do |
|---|---|
| **Free project pauses** | Supabase free projects pause after about 7 days with no activity. Open the Supabase dashboard and click **Restore project** if that happens. Regular use by members prevents it. |
| **Backups** | The free plan has no automatic downloadable backup. Once a month, go to **Table Editor**, open each table and use **Export to CSV**, or use **Reports and Exports** in the app. |
| **Passwords** | Never share the Supabase password or the `service_role` key. The `anon`/publishable key is meant to be in the app, because the security rules protect the data. |
| **Mobile number change** | If you change a member's mobile number, also set a new **Reset Password** for them once. This updates their hidden login ID. |
| **More than one admin** | **Reports and Exports**, then **Settings, Admins & Backup**, then **Add Admin**. |

## Troubleshooting

**First, tap "Login help" on the login page.** Type the mobile number and the password you are using and press **Run check**. It checks your Supabase address and key, the sign-in settings, the login itself, and whether the login is connected to an admin or member. The messages below are what the app now shows.

| What you see | Cause and fix |
|---|---|
| "Mobile number or password is incorrect. (If you just created this login in Supabase...)" | Either the password is wrong, or the Auth user's email is not exactly `<mobile>@ytccms.app`. Check **Authentication, Users**: the email must match character for character. To set a new password, run the SQL below. |
| "The login ... exists but is not confirmed" | The user was created without **Auto Confirm User**. Fix with the SQL below, or open the user in **Authentication, Users** and confirm it. |
| "The password is correct, but the login ... is not linked to an administrator record yet" | Run `select link_logins();` in the SQL Editor (step E2). If it says the function does not exist, run `supabase/schema_update_logins.sql` first. |
| "This number is a member. Please use the Member Login tab" (or the reverse) | You chose the wrong tab at the top of the login box. |
| "Email sign-in is switched off in Supabase" | Authentication, Sign In / Providers, Email: turn **Enable Email provider** ON. |
| "Cannot reach Supabase" or "The Supabase key in js/config.js is wrong" | Copy the Project URL and the anon / publishable key again into `js/config.js` (Part F2), with no spaces. |
| Adding a member says "Could not update login" or "Edge Function" error | The `manage-user` function is not deployed or is old. Redeploy it from `supabase/functions/manage-user/index.ts` (Part D). |
| "new row violates row-level security policy" | The admin record or its connection is missing (step E2), or you are logged in as a member. |
| Old version still shows on phones | Increase the version in `sw.js`, upload the changed files again, then close and reopen the app. |
| Photo or document will not save | Uploaded documents must be 700 KB or less. Use a Drive link for larger files. |

**SQL fixes (SQL Editor, New query, Run).** Replace the number with the person's mobile number.

```sql
-- 1. See every login, and whether it is confirmed
select email, email_confirmed_at is not null as confirmed from auth.users order by created_at;

-- 2. Confirm a login that was created without "Auto Confirm User"
update auth.users set email_confirmed_at = now()
where email = '9849532404@ytccms.app' and email_confirmed_at is null;

-- 3. Set a new password for a login (here: Welcome@123)
update auth.users set encrypted_password = crypt('Welcome@123', gen_salt('bf'))
where email = '9849532404@ytccms.app';

-- 4. Connect all logins to their admin / member records
select link_logins();
```

If step 3 says `function crypt does not exist`, write it as `extensions.crypt('Welcome@123', extensions.gen_salt('bf'))`.

---

### Quick checklist
- [ ] Supabase project created
- [ ] `schema.sql` run, 16 tables visible
- [ ] Email confirmation OFF and public sign-up OFF
- [ ] `manage-user` function deployed
- [ ] Admin logins created in Authentication > Users (Auto Confirm ticked) and connected with `select link_logins();`
- [ ] `js/config.js` set to `storage: 'supabase'` with the URL and key pasted in
- [ ] Logged in as 9849532404 and can see the Login Accounts tab
- [ ] Test member added and logged in
- [ ] App uploaded (GitHub Pages / Netlify), link opens on a phone
- [ ] Members added and link shared




TvncMfKm3mVpTkO8

https://tjldkhegvwsekqwowtxr.supabase.co

sb_publishable_4CgDoSci-icdDdGd7R662g_qCqJNxxW


https://tjldkhegvwsekqwowtxr.supabase.co

sb_publishable_4CgDoSci-icdDdGd7R662g_qCqJNxxW


postgresql://postgres:[YOUR-DATABASE-PASSWORD]@db.tjldkhegvwsekqwowtxr.supabase.co:5432/postgres


Ytc@0328