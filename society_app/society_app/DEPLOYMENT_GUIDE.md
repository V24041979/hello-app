# Deploying the Society App for All Members (Free)

**Yes, you can deploy this app through GitHub.** It is called **GitHub Pages**. It is free and gives you a permanent web link. Netlify is an equally free option that needs no account setup beyond sign-up, and it is slightly easier.

The app is only HTML, CSS and JavaScript files, so there is nothing to install on a server. The members' data lives in Supabase, not in GitHub.

## Do this first: switch the app to Supabase

If you skip this, every member's phone will have its own separate empty database.

1. Finish **Parts A to F of `SUPABASE_BEGINNER_GUIDE.md`** (create the Supabase project, tables, first admin, and fill in `js/config.js`).
2. Open `js/config.js` and check that it says `storage: 'supabase'` with your Project URL and anon key.
3. Test on your own computer: double-click `index.html`, log in as admin, and add a test member.

Only deploy after this works.

## Which files to upload

Upload **only** these items from the `society_app` folder:

| Upload | Do not upload |
|---|---|
| `index.html`, `manifest.json`, `sw.js` | `supabase/` folder |
| `css/` folder | `templates/` folder |
| `js/` folder (includes `config.js`) | `*.md` guide files |
| `assets/` folder | any backup (`.json`), login list (`.csv`) or member Excel file |

Never upload your database password or the Supabase `service_role` / "secret" key. The **anon / publishable** key in `config.js` is meant to be public. The security rules in Supabase protect the data.

---

## Option A - GitHub Pages (free, permanent link)

### A1. Create a GitHub account
1. Go to <https://github.com/signup>.
2. Sign up with your **personal email**, choose a username (for example `ytccms`) and confirm your email.

### A2. Create the repository
1. Click the **+** at the top right, then **New repository**.
2. **Repository name:** `society-app` (lower case, no spaces).
3. Choose **Public**. GitHub Pages is free only for public repositories. This is safe, because the repository holds only the app code and no member data.
4. Tick **Add a README file**. This makes the upload screen easier to find.
5. Click **Create repository**.

### A3. Upload the files
1. In your new repository click **Add file**, then **Upload files**.
2. Open the `society_app` folder on your computer. Select `index.html`, `manifest.json`, `sw.js` and the folders `css`, `js` and `assets`, and **drag them all onto the GitHub page**. Use Chrome or Edge, which keep the folder structure when you drag folders.
3. Wait until every file shows as uploaded (about 30 files).
4. Scroll down and click **Commit changes**.
5. Check that the repository's main page shows `index.html`, `sw.js`, `manifest.json` and the folders `css`, `js`, `assets` directly. If it shows one folder called `society_app` instead, the files are one level too deep. Delete the repository contents and upload again from **inside** the folder.

### A4. Turn on GitHub Pages
1. In the repository click **Settings** (top row of tabs).
2. In the left menu click **Pages**.
3. Under **Build and deployment**, set **Source** to **Deploy from a branch**.
4. Under **Branch**, choose **main** and the folder **/ (root)**, then click **Save**.
5. Wait 1 to 3 minutes and refresh the page. A banner appears: **Your site is live at `https://YOURNAME.github.io/society-app/`**.
6. Copy that link.

### A5. Test it
1. Open the link on your phone and on a computer.
2. Log in on the **Admin Login** tab.
3. On a second phone, log in as a test member. Change something as admin (for example post an announcement) and check that the member sees it. This confirms it works for many users at once.

### A6. Updating the app later
1. Change the files on your computer.
2. **Increase the version number** in the first line of `sw.js` (for example `ytccms-v4` to `ytccms-v5`). If you skip this, phones may keep showing the old version.
3. In the repository click **Add file**, then **Upload files**, drag the changed files in (same names replace the old ones), and **Commit changes**.
4. Wait about a minute. Members close and reopen the app to get the new version.

---

## Option B - Netlify (easiest: drag and drop)

1. Create a free account at <https://app.netlify.com/signup> with your personal email.
2. Go to <https://app.netlify.com/drop> while logged in.
3. Prepare a folder that contains only the items from the "Upload" column above, with `index.html` directly inside it.
4. Drag that folder onto the page. In a few seconds you get a link like `https://random-name-123.netlify.app`.
5. Click **Site configuration**, then **Change site name**, and choose something like `ytccms`. The link becomes `https://ytccms.netlify.app`.
6. To update: open the site, go to **Deploys**, and drag the updated folder in. Increase the `sw.js` version first.

## Option C - Cloudflare Pages
Free, fast and very reliable. Go to <https://dash.cloudflare.com>, then **Workers & Pages**, then **Create**, then **Pages**, then **Upload assets**. Name the project, drag in the same folder and click **Deploy**. You get `https://yourname.pages.dev`.

## Which one should I choose?

| | GitHub Pages | Netlify | Cloudflare Pages |
|---|---|---|---|
| Cost | Free | Free | Free |
| Difficulty | Medium (about 10 minutes) | Easiest | Easy |
| Link looks like | `name.github.io/society-app` | `name.netlify.app` | `name.pages.dev` |
| Keeps old versions | Yes (history) | Yes | Yes |
| Needs public code | Yes | No | No |

All three work equally well for 100 to 200 members. Pick **Netlify** if you want the least effort, or **GitHub Pages** if you want your files stored safely with a history of every change.

---

## Share the app with members

1. Make sure you have added all members (Admin portal, **Member Management**, **Import Excel / CSV**) and saved the login list.
2. Send this on WhatsApp, with each member's own password:

> Dear Member, the YESU THIRUHRUDAYA CATHOLIC CHRISTIAN MINORITY SOCIETY app is now available.
> Open this link on your phone: **https://yourname.github.io/society-app/**
> Login with your registered mobile number. Your temporary password is: ______ . You will be asked to set a new password after you log in.
> **Android (Chrome):** tap the menu (3 dots), then **Install app** or **Add to Home screen**.
> **iPhone (Safari):** tap Share, then **Add to Home Screen**.

3. Put a **QR code** of the link on the society notice board. Any free QR generator (search "QR code generator") will make one from the link.
4. Ask a few members to log in first. Fix any problems before you send it to everyone.

## After going live

- **Supabase free projects pause after about 7 days with no activity.** Regular use by members prevents this. If it pauses, open the Supabase dashboard and click **Restore project**.
- **Back up monthly:** in Supabase **Table Editor**, open each table and use **Export to CSV**. Also use the app's **Reports and Exports**.
- **Forgotten passwords:** Admin portal, **Member Management**, **Edit**, enter a new **Reset Password**, **Save**.
- **Change of mobile number:** edit the member and also set a new **Reset Password** once.
- **The permanent administrator 9849532404** can never be deleted or deactivated. Its login is created in Supabase once (step E1 of `SUPABASE_BEGINNER_GUIDE.md`) and the **Login Accounts** tab is visible only to it.

## Troubleshooting

| Problem | Fix |
|---|---|
| The link shows **404** | Pages is not turned on yet (step A4), or you opened the wrong link. Wait 3 minutes and check the exact link under Settings, Pages. |
| 404 and the repository shows a `society_app` folder | The files are one level too deep. Upload the contents so `index.html` is at the top of the repository. |
| Page opens but has no colours or logo | The `css` or `assets` folder was not uploaded. Upload it. |
| Page says "Supabase is not configured yet" | `js/config.js` still has the placeholder URL or key, or was not uploaded. |
| Members see an empty database or cannot log in | `config.js` still says `storage: 'local'`. Change it to `'supabase'` and upload it again. |
| An old version still shows | Increase the version in `sw.js`, upload it, and ask members to close and reopen the app. On a computer, press Ctrl+F5. |
| "Install app" does not appear | The link must start with `https://`. Open it in Chrome (Android) or Safari (iPhone). |
