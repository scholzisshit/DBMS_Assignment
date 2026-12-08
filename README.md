```text
  ████████╗██████╗ ██╗██████╗ ███████╗████████╗███████╗██████╗ 
  ╚══██╔══╝██╔══██╗██║██╔══██╗██╔════╝╚══██╔══╝██╔════╝██╔══██╗
     ██║   ██████╔╝██║██████╔╝███████╗   ██║   █████╗  ██████╔╝
     ██║   ██╔══██╗██║██╔═══╝ ╚════██║   ██║   ██╔══╝  ██╔══██╗
     ██║   ██║  ██║██║██║     ███████║   ██║   ███████╗██║  ██║
     ╚═╝   ╚═╝  ╚═╝╚═╝╚═╝     ╚══════╝   ╚═╝   ╚══════╝╚═╝  ╚═╝
   =============================================================
   FRIENDS' TRIP PLANNER & MANAGEMENT SYSTEM // GRID_DAILY_01-05
   9-Table 3NF MySQL Database + Node.js/Express + Live Web UI
   =============================================================
```

A full-stack **Database Management System (DBMS)** mini-project built with **MySQL**, **Node.js**, **Express**, and a retro/cyberpunk brutalist interface (`grid-daily.html`). Tripster lets groups of friends plan multi-destination trips, manage invitations, organize itineraries and bookings, split shared expenses using **ACID transactions**, and track pending settlements.

---

## System Architecture

```text
+-------------------------------------------------------------------+
|                   FRONTEND (grid-daily.html)                      |
|  [01 Trips] [02 Friends & ER] [03 Itinerary] [04 Splits] [05 SQL] |
|  + Live SQL_ACTIVITY.LOG & Draggable Desktop of Chaos Windows     |
+---------------------------------+---------------------------------+
                                  | fetch('/api/...')
                                  v
+-------------------------------------------------------------------+
|                 BACKEND (server.js + db.js)                       |
|  Node.js + Express REST API + mysql2/promise Connection Pool      |
|  ACID Transactions (beginTransaction / commit / rollback)         |
+---------------------------------+---------------------------------+
                                  | TCP 127.0.0.1:3306
                                  v
+-------------------------------------------------------------------+
|                  DATABASE (MySQL: tripster_db)                    |
|  9 Normalized Tables (3NF) + PK / FK / UNIQUE / CHECK / ENUM      |
+-------------------------------------------------------------------+
```

---

## ER Diagram & 9-Table 3NF Schema

![Tripster ER Diagram](./docs/tripster_er_diagram.png)

### Table Breakdown
| # | Table | Purpose | Key Relationships |
|---|---|---|---|
| 1 | `users` | Friend profiles, phone, email, UPI ID | `1:N` → `trips`, `bookings`, `expenses` |
| 2 | `trips` | Trip name, dates, budget, status, organizer | `N:1` → `users(created_by)` |
| 3 | `destinations` | Master catalog of cities & categories | `1:N` → `trip_destinations`, `itinerary_activities` |
| 4 | `trip_destinations` | **M:N** junction: multiple destinations per trip | `N:1` → `trips`, `N:1` → `destinations` |
| 5 | `trip_members` | **M:N** junction: participation, invitations & reviews | `N:1` → `trips`, `N:1` → `users` |
| 6 | `itinerary_activities` | Day-by-day scheduled activities & estimated costs | `N:1` → `trips`, `N:1` → `destinations` |
| 7 | `bookings` | `Accommodation` & `Transport` bookings | `N:1` → `trips`, `N:1` → `users(booked_by)` |
| 8 | `expenses` | Shared expenses paid by a member | `N:1` → `trips`, `N:1` → `users(paid_by)`, `N:1` → `bookings` |
| 9 | `expense_splits` | Individual member shares, paid amounts & settlement status | `N:1` → `expenses`, `N:1` → `users` |

---

## Normalization (1NF → 2NF → 3NF)

```text
  [Unnormalized] ──(Atomic values, no repeating groups)──> [1NF]
        │
  [1NF] ──(Full functional dependency on entire PK)──────> [2NF]
        │
  [2NF] ──(Zero transitive dependencies Non-Key -> Non-Key)──> [3NF]
```

- **1NF:** Multi-valued lists (destinations per trip, friends per trip, expense shares) are decomposed into atomic rows in `trip_destinations`, `trip_members`, and `expense_splits`.
- **2NF:** Destination details (`city`, `category`) depend only on `destination_id` (kept in `destinations`), and user details (`full_name`, `upi_id`) depend only on `user_id` (kept in `users`) — eliminating partial dependencies.
- **3NF:** Non-key attributes depend *only* on their table's primary key:
  - `trips` does not store `organizer_phone` (which depends on `created_by → users.user_id`).
  - `expenses` does not store `payer_upi_id` (which depends on `paid_by → users.user_id`).
  - `expense_splits` does not store `trip_id` or `paid_by` (which depend on `expense_id → expenses.expense_id`).

---

## SQL Queries & ACID Transaction (`sql/03_queries.sql`)

Includes **22 meaningful SQL queries** and **1 ACID transaction**:
- **Queries 1–4:** `SELECT`, `WHERE`, `ORDER BY`, `DISTINCT`
- **Queries 5–8:** Aggregate functions (`COUNT`, `SUM`, `AVG`, `MIN`, `MAX`)
- **Queries 9–11:** `GROUP BY` and `HAVING` (over-threshold trips, multi-trip users, pending dues)
- **Queries 12–16:** `INNER JOIN`, `LEFT JOIN`, and 3–4 table joins (destination routes, budget vs. spent, who paid vs. who owes, reviews)
- **Queries 17–19:** Scalar, `NOT IN`, and `EXISTS` subqueries
- **Queries 20–22:** `UPDATE` (accept invite, settle split) and `DELETE` (remove activity)
- **ACID Transaction:** `START TRANSACTION ... INSERT INTO expenses ... INSERT INTO expense_splits ... COMMIT`

---

## Web Application Features (`grid-daily.html` + `server.js`)

| Tab | Module | Capabilities |
|---|---|---|
| **01** | **Trips Planner** | Search & filter trips, create trip (transactional), budget progress bar, update status, delete trip |
| **02** | **Friends & Routes** | Add friends, add cities to catalog, link destinations to trips, send/accept/decline invites, submit reviews, view **ER Diagram** |
| **03** | **Itinerary & Bookings** | Add/update/delete itinerary activities and `Accommodation` / `Transport` bookings |
| **04** | **Expenses & Splits** | Record shared expense & auto-split across selected friends via **MySQL ACID Transaction**; settle pending balances |
| **05** | **SQL Reports** | Live member balance sheet (Paid vs. Share vs. Pending), global pending dues, category breakdown, reviews, & **Live SQL Query Showcase** |

### REST API Endpoints
- `GET /api/health` — Live MySQL connection check
- `GET / POST /api/users` — List & create friends
- `GET / POST /api/destinations` — List & create destinations
- `GET / POST / PATCH / DELETE /api/trips` — Trip CRUD + search/status filter
- `GET /api/trips/:id/details` — Aggregated trip data, splits, and member balances
- `POST / DELETE /api/trip-destinations` — Manage trip routes
- `POST / PATCH /api/members/...` — Invitations & trip reviews
- `POST / PATCH / DELETE /api/activities` — Itinerary management
- `POST / PATCH / DELETE /api/bookings` — Accommodation & transport bookings
- `POST /api/expenses` & `PATCH /api/splits/:id/settle` — Transactional expense splitting & settlements
- `GET /api/reports/overview` & `GET /api/reports/preset/:key` — Live SQL analytics & viva preset queries

---

## Repository Structure

```text
DBMS assignment/
├── sql/
│   ├── 01_schema.sql              # 9-table 3NF MySQL DDL + constraints
│   ├── 02_seed_data.sql           # Realistic sample dataset
│   └── 03_queries.sql             # 22 SQL queries + 1 ACID transaction
├── docs/
│   ├── SUBMISSION_DOCUMENTATION.md # Complete report (schema, 3NF, queries & outputs)
│   ├── project_report_and_viva.md  # Report & Viva Q&A cheat sheet
│   └── tripster_er_diagram.png     # Exported MySQL Workbench ER diagram
├── server.js                      # Express REST API server
├── db.js                          # mysql2/promise connection pool
├── grid-daily.html                # Retro/brutalist Tripster web frontend
├── package.json                   # Node.js dependencies
├── .env.example                   # Environment template
└── .gitignore                     # Excludes .env and node_modules/
```

---

## Setup & Run Locally

### 1. Load Database in MySQL
Run the scripts in **MySQL Workbench** (or CLI) in order:
1. `sql/01_schema.sql` — creates `tripster_db` and all 9 tables
2. `sql/02_seed_data.sql` — populates sample data
3. `sql/03_queries.sql` — *(optional)* runs all 22 queries & transaction

### 2. Configure Environment & Start Server
```bash
cp .env.example .env
# Edit .env and set DB_PASSWORD=your_mysql_root_password

npm install
npm start
```

### 3. Open the App
Visit **http://localhost:3000** in your browser and click **`[ INITIALIZE_SYSTEM ]`**.

---

## Documentation
- Full Submission Report & Query Outputs: [`docs/SUBMISSION_DOCUMENTATION.md`](./docs/SUBMISSION_DOCUMENTATION.md)
- Normalization & Viva Q&A: [`docs/project_report_and_viva.md`](./docs/project_report_and_viva.md)
