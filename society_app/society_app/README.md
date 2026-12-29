# YTCCM Society App

**YESU THIRUHRUDAYA CATHOLIC CHRISTIAN MINORITY SOCIETY**
Regd. No: 1235 of 2023 | H.No: 1-9, Bachupally Village, Kandukur Mandal, Rangareddy Dist. PIN 501359 | Cell: 9030268714

A web app and installable mobile app (PWA) for 100 to 200 members, built with plain HTML, CSS and JavaScript. It has no server and no build step.

## Run it
1. Keep the whole folder together and open `index.html` in Chrome or Edge. Double-clicking works.
   Or serve the folder with any static server (`python -m http.server 8080`) and open `http://localhost:8080`.
2. First login (Admin tab): mobile `9030268714` or `9849532404`, password `Admin@123`. You are asked to change the password straight away. **9849532404 is a permanent administrator**: it cannot be deleted, deactivated or have its mobile number changed.
3. Optional: go to **Reports and Exports > Settings, Admins & Backup > Load Demo Data** to try the app with sample members.
   Demo members log in with mobiles `9876500001` to `9876500008` and password `Member@123`.

## Files
```
index.html            page shell
css/styles.css        navy animated background, pastel cards, responsive/mobile layout
css/print.css         receipts and printed reports
js/utils.js           icons, modal, toast, form builder, tables, CSV/Excel/print helpers
js/config.js          THE ONE FILE TO EDIT: storage ('local' or 'supabase'), Supabase URL and key
js/db.js              DATA LAYER - browser storage (IndexedDB, falls back to localStorage)
js/storage.js         picks db.js or supabase-adapter.js according to config.js
js/common.js          shared logic: subscription status, member/family/payment forms, receipt
js/member.js          Member portal - 7 tabs
js/admin.js           Admin portal - Dashboard, Members, Family, Subscriptions, Payments
js/admin2.js          Admin portal - Announcements (+Documents, Messages), Meetings, Reports, Settings
js/demo.js            optional sample data
js/app.js             login, shell, routing
js/supabase-adapter.js  Supabase data layer
supabase/schema.sql   tables + security rules + storage buckets
supabase/functions/   Edge Function that creates member logins
supabase/schema_update_loans.sql  adds only the loan tables to an older Supabase project
supabase/schema_update_permanent_admin.sql  adds the permanent admin to an older Supabase project
supabase/schema_update_funds_upi.sql  adds UPI settings and the Funds tables to an older Supabase project
supabase/schema_update_logins.sql  adds Login Accounts, link_logins(), admin photo, loan guarantor link (and a fix) to an older Supabase project
supabase/migrate.html one-time copy of browser data to Supabase
templates/            Excel and CSV templates for the member import
SUPABASE_BEGINNER_GUIDE.md  step-by-step Supabase setup for beginners
SUPABASE_MIGRATION.md  short technical migration notes
DEPLOYMENT_GUIDE.md   put the app online (GitHub Pages / Netlify / Cloudflare)
manifest.json, sw.js  "Install app" and offline support
```

## How the app works
**Member portal** (login with registered mobile number and password): My Profile (with photo), Family Details, Subscription Status, Payment History (receipts can be printed), Loans & Interest (view only), Society Funds (what the admin has published), UPI payment (QR + UPI ID + "I have paid"), Announcements (with upcoming meetings), Documents, Contact Administrators (office bearers, call or WhatsApp, and messages with replies).

**Admin portal** (login with the admin's mobile number and password): Dashboard, Member Management, Family Management, Subscription Management, Payment Management, Loan Management, Funds & Accounts, WhatsApp Messages, Announcement Management (announcements, documents and member messages), Meeting Management (agenda, minutes and attendance) and Reports and Exports.

- **Member fields:** photo, full name, father/spouse name, gender, date of birth, marital status, blood group, occupation, mobile (the login ID), alternate mobile, e-mail, address, emergency contact, membership no (auto), date of joining, type, monthly subscription, status and remarks. The admin also sets or resets the password.
- **Deleting members:** a member who has payment records cannot be deleted, to protect accounts. Set them to *Inactive* instead.
- **Subscriptions:** "Generate Monthly Subscriptions" raises one due per active member for the chosen month. Status (Paid / Partial / Pending / Overdue) is calculated from the payments, so it is always correct.
- **Payments:** the receipt number is generated automatically. A payment can be linked to a subscription or recorded as a donation, building fund or fine.
- **Import members:** Member Management > Import Excel / CSV. Accepts .xlsx and .csv, checks every row before saving, skips members already registered (or updates them if you choose), creates member numbers and passwords automatically, and gives you a login list to download or send by WhatsApp.
- **Loans:** Admin > Loan Management records each loan (member, amount, date, interest rate per year or per month, simple or compound, period, due date) and every repayment. Interest is calculated daily up to today (or any "as on" date you choose). Repayments are adjusted against interest first, then principal. You can print a loan statement and a repayment receipt. Members see their own loans, interest as on today, repayments and total payable under Loans & Interest. They cannot change anything.
- **UPI payments:** the UPI ID (9030268714@ybl) and QR code are shown to members on Subscription Status, Loans, Payment History and Contact Administrators, with a "Pay with UPI app" button and an "I have paid" form that sends the UPI reference to the admin. Admins can show or print the QR from Payment Management and from the payment / repayment forms. The UPI ID and the QR image can be changed in Settings. `assets/upi-qr.png` is a QR generated from the UPI ID; upload your own QR image in Settings to replace it.
- **WhatsApp:** Admin > WhatsApp Messages. Pick members (one, ticked ones, or a filter such as "with pending dues"), choose or write a message, tick the details to add from each member's own record (dues, loan and interest, UPI details, last payment, login details), and send. WhatsApp opens with the text ready for each member and you press Send (WhatsApp does not allow websites to send messages automatically). Shortcuts: a WhatsApp button on every member, and Remind buttons on subscriptions and loans.
- **Funds & Accounts:** Admin > Funds & Accounts shows total society fund, cash in hand, amount in bank, loans to members, interest, income and expenses by category and special funds. Subscriptions, donations, fines and loan repayments come from the app automatically; the admin adds other income, expenses and cash/bank transfers (add / edit / delete). **Publish to Members** saves a snapshot of the sections the admin chooses; members see only that in Society Funds.
- **Top ribbon:** the Sacred Heart Church photo (`assets/church.jpg`) and then the logged-in person's name (with Admin designation or Member number) are shown at the top right, for members and admins. To change the photo, replace `assets/church.jpg` with another square image of the same name. Click it to open My Profile (member) or My Account (admin: photo, name, designation, password).
- **Login Accounts (permanent administrator 9849532404 only):** lists every member's and admin's login mobile number and the default or temporary password that was issued to them, with Reset to default (Ytc@ + last 4 digits of the mobile), Set password, WhatsApp and CSV export. A password a person has chosen themselves is stored only as a one-way hash, so it shows as "Set by the user"; reset it to default if forgotten. In Supabase this is the `login_accounts` table, readable only by the permanent admin.
- **Dropdowns:** Occupation (members) and Occupation / Education (family) are dropdown lists with an "Other" box. Guarantor on a loan is a dropdown of all members with their membership numbers (or type a non-member).
- **Reports:** Member Directory, Family Details, Outstanding Dues, Payment Collection (by dates), Member-wise Subscription Summary, Meeting Attendance, Loan Summary (as on any date) and Loan Repayments. Each can be exported to CSV or Excel, or printed as PDF.

## Important: limits of browser storage
- Data lives in **this browser on this device only**. A member opening the app on their own phone sees an empty database.
- Use this version for building, testing and training. Download a backup often (Settings > Download Backup). Clearing browser data erases everything.
- Login passwords are hashed (SHA-256) but browser-only login is **not real security**, because anyone with access to the device could read its storage. Use Supabase (see `SUPABASE_MIGRATION.md`) before real member data goes live.
- Photos are resized to about 260 px. Uploaded documents are limited to 700 KB. For larger files paste a Google Drive or OneDrive link.
