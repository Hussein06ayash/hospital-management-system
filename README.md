# Hospital Management Database System

A PostgreSQL database and website for managing patients, doctors, appointments, room admissions, prescriptions and billing.

The website is static HTML, CSS and JavaScript, and can be hosted on GitHub Pages. Supabase provides PostgreSQL, authentication, the Data API, row-level security, views, and database triggers.

## Tech Stack

| Layer | Technology |
| --- | --- |
| Database | PostgreSQL (Supabase): 13 tables, 8 views, triggers, functions and a stored procedure |
| Security | Supabase Auth, row-level security, GRANT/REVOKE |
| Website | HTML, CSS, JavaScript |
| Hosting | GitHub Pages |

## Main Features

- Staff email and password login
- Approved-staff authorization
- Dashboard with live database totals
- Add, search, update, and delete operations
- Column filters and sortable table headings
- Pagination and selectable page sizes
- Live record and report result counts
- Status badges and direct row editing
- Human-readable patient, doctor, department, medication and billing labels instead of foreign-key numbers
- One-click data refresh and CSV export
- Light and dark interface themes
- Dashboard quick actions for common records
- Departments, doctors, patients, rooms, appointments, admissions, medical records, prescriptions, medications, bills, and payments
- Prepared joined reports
- CSV export
- Capacity-aware room and bed availability updates
- Automatic medication stock updates
- Automatic bill payment-status updates
- Responsive desktop and mobile layout

## Data Rules Checked by the Database

Every rule below is enforced inside PostgreSQL, so it holds for the website, the Data API and the SQL Editor alike:

- A room cannot take more patients than its beds, and a room under maintenance takes none; room status is always calculated.
- A patient can have only one open admission, and only one appointment at a given time; a doctor cannot be booked twice at the same time.
- A prescription item takes its quantity from stock and is refused when there is not enough; deleting it puts the stock back.
- A bill comes from exactly one appointment, admission or prescription, belongs to that source's patient, and each source is billed once.
- A payment cannot exceed what is still owed or be dated before its bill; the bill status (Unpaid, Partially Paid, Paid) is always calculated.
- Medical records and payments are kept: a patient with records, or a bill with payments, cannot be deleted.
- Only `admin` accounts can delete records; `staff` accounts can view, add and edit.

## Required Setup

Follow [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) from beginning to end.

The short version is:

1. Create a Supabase project.
2. Run `supabase/01_schema.sql`, `02_functions_triggers.sql`, `03_views.sql` and `04_seed_data.sql` in the SQL Editor, in that order.
3. Create a Supabase Auth user, put its e-mail in `supabase/07_security.sql`, and run that file (it also approves the user as `admin`).
4. Copy the project URL and publishable key into `js/config.js`.
5. Upload the repository contents to GitHub.
6. Enable GitHub Pages from the `main` branch and repository root.

`05_queries.sql` and `06_transactions.sql` hold example queries and COMMIT/ROLLBACK demonstrations.

## Project Structure

| Path | Purpose |
| --- | --- |
| `index.html` | Staff login page |
| `app.html` | Main management application |
| `css/styles.css` | Responsive interface styling |
| `js/config.js` | Supabase URL and publishable key |
| `js/supabase-client.js` | Supabase browser client initialization |
| `js/login.js` | Login and session handling |
| `js/app.js` | Dashboard, CRUD, reports, and CSV export |
| `supabase/01_schema.sql` | Tables, keys, constraints, referential actions and indexes |
| `supabase/02_functions_triggers.sql` | Functions, triggers and the `record_payment` procedure |
| `supabase/03_views.sql` | Eight report views |
| `supabase/04_seed_data.sql` | 275 fictional sample rows and verification queries |
| `supabase/05_queries.sql` | Expert queries: joins, aggregation, subqueries, division |
| `supabase/06_transactions.sql` | COMMIT, ROLLBACK and SAVEPOINT demonstrations |
| `supabase/07_security.sql` | RLS, GRANT/REVOKE, staff approval, read-only role, SQL-injection demo |
| `supabase/local_testing/` | Local test scripts and results (never run on Supabase) |
| `DEPLOYMENT_GUIDE.md` | Complete setup instructions |
| `SECURITY.md` | Required security rules |

## Database Tables

| Area | Tables |
| --- | --- |
| Staff and structure | `staff_profiles`, `department`, `doctor`, `room` |
| Patients and care | `patient`, `appointment`, `admission`, `medical_record` |
| Medicine | `medication`, `prescription`, `prescription_item` |
| Billing | `bill`, `payment` |

## Local Preview

Open a terminal in the repository folder and run:

```bash
python -m http.server 8000
```

Then visit:

```text
http://localhost:8000
```

The Supabase project must already be configured for login and database access to work.

## Important

The publishable key or legacy anonymous key may be used in `js/config.js` because database access is protected by Supabase Auth and RLS.

Never place the service-role key, secret key, database password, or personal access token in this repository.

## Tests

`supabase/local_testing/` contains scripts that build the database from scratch on a local PostgreSQL server
and check its data rules, access control, features and concurrent bookings. Never run them on Supabase.

```bash
cd supabase/local_testing
sh run_all_tests.sh "psql -X -h localhost -p 5432 -U postgres" hospital_test
```

## Sample Data

All patients, doctors and records in this repository are fictional.
