# Tripster – Friends' Trip Planner and Management System
**DBMS Mini-Project Report, 3NF Normalization Proof & Viva Guide**

---

## 1. Project Description & Objectives
**Tripster** is a relational database and web application designed to help groups of friends collaboratively plan trips, invite members, manage multi-destination routes, organize day-by-day itineraries, track hotel and transportation bookings, split shared expenses, and settle pending balances.

### Objectives
- Design a clean, anomaly-free **Third Normal Form (3NF)** MySQL database within the **7–9 table** guideline (9 tables).
- Model real-world **1:1**, **1:N**, and **M:N** relationships (one user in multiple trips, one trip with multiple destinations, expenses shared among multiple friends).
- Enforce data integrity using `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `ENUM`, `NOT NULL`, and `CHECK` constraints.
- Demonstrate practical SQL proficiency (22 queries + ACID transaction) and connect a functional Node.js + Express + MySQL web interface (`grid-daily.html`).

---

## 2. Database Schema & Table Justification (9 Tables)

| # | Table | Purpose | Key Relationships |
|---|---|---|---|
| 1 | `users` | Friend profiles & UPI IDs | `1:N` with `trips`, `bookings`, `expenses` |
| 2 | `trips` | Core trip metadata & budget | `N:1` → `users(created_by)` |
| 3 | `destinations` | Master destination catalog | `1:N` with `trip_destinations`, `itinerary_activities` |
| 4 | `trip_destinations` | Resolves **M:N** between `trips` & `destinations` with visit order & dates | `N:1` → `trips`, `N:1` → `destinations` |
| 5 | `trip_members` | Resolves **M:N** between `trips` & `users` (membership, invitations, 1 review per member per trip) | `N:1` → `trips`, `N:1` → `users` |
| 6 | `itinerary_activities` | Scheduled activities per trip & destination | `N:1` → `trips`, `N:1` → `destinations` |
| 7 | `bookings` | Hotel (`Accommodation`) & travel (`Transport`) bookings | `N:1` → `trips`, `N:1` → `users(booked_by)` |
| 8 | `expenses` | Shared expenses paid by one friend (optionally linked to a booking) | `N:1` → `trips`, `N:1` → `users(paid_by)`, `N:1` → `bookings` |
| 9 | `expense_splits` | Individual member shares, paid amounts & settlement status | `N:1` → `expenses`, `N:1` → `users` |

---

## 3. Normalization Up to Third Normal Form (3NF)

### First Normal Form (1NF)
- **Rule:** Every column holds atomic (indivisible) values; no repeating groups; every table has a primary key.
- **How Tripster satisfies 1NF:** Instead of storing comma-separated destinations (`"Goa, Gokarna"`) or comma-separated friend names inside `trips`, we decomposed them into `trip_destinations` and `trip_members`. Similarly, expense shares are stored as individual atomic rows in `expense_splits`.

### Second Normal Form (2NF)
- **Rule:** Must be in 1NF, and every non-key attribute must be **fully functionally dependent** on the entire primary key (no partial dependencies).
- **How Tripster satisfies 2NF:**
  - Every table uses a single-column surrogate PK (`trip_dest_id`, `member_id`, `split_id`, etc.) with unique composite constraints (`UNIQUE(trip_id, user_id)`).
  - In `trip_destinations`, `city` and `state_or_country` depend only on `destination_id`, not on `(trip_id, destination_id)`. Keeping them in `destinations` eliminates partial dependency.
  - In `trip_members`, `full_name`, `email`, and `upi_id` depend only on `user_id`, so they live in `users`, not `trip_members`.

### Third Normal Form (3NF)
- **Rule:** Must be in 2NF, and there must be **no transitive dependencies** (non-key attribute → non-key attribute).
- **Functional Dependencies (FDs):**
  - `users`: `user_id → {full_name, email, phone, upi_id, created_at}`, `email → user_id`
  - `trips`: `trip_id → {trip_name, description, start_date, end_date, estimated_budget, trip_status, created_by}`
  - `destinations`: `destination_id → {city, state_or_country, category}`
  - `expenses`: `expense_id → {trip_id, paid_by, booking_id, title, category, amount, expense_date}`
  - `expense_splits`: `split_id → {expense_id, user_id, owed_amount, paid_amount, settlement_status, settled_at}`
- **Transitive Dependency Eliminated:**
  - `trip_id` does **not** store `organizer_name` or `organizer_phone` (which depend on `created_by → user_id`).
  - `expenses` does **not** store `payer_upi_id` (which depends on `paid_by → user_id`).
  - `expense_splits` does **not** store `trip_id` or `paid_by` (which depend on `expense_id → expenses`).

### Anomaly Prevention
- **Insertion Anomaly:** Can add a new destination to `destinations` or a new friend to `users` without creating a trip first.
- **Update Anomaly:** Updating a user's `upi_id` or `phone` happens in one row of `users`, automatically reflected across all trips and splits.
- **Deletion Anomaly:** Deleting an itinerary activity or a trip does not delete master `users` or `destinations` records.

---

## 4. Viva Quick-Reference Q&A

1. **Why 9 tables instead of 12+?**
   - Combining `Accommodation` and `Transport` into `bookings` with a `booking_type` ENUM avoids two nearly identical tables, and storing `review_rating`/`review_comment` on `trip_members` enforces 1 review per member per trip cleanly within the 7–9 table limit.
2. **How do you handle M:N relationships?**
   - `Trips ↔ Users` is resolved via `trip_members`; `Trips ↔ Destinations` is resolved via `trip_destinations`; `Expenses ↔ Users` is resolved via `expense_splits`.
3. **Why use a Transaction (`START TRANSACTION ... COMMIT`) for expenses?**
   - Recording a shared expense requires inserting 1 row into `expenses` and *N* rows into `expense_splits`. If any split insert fails (e.g., constraint violation), `ROLLBACK` ensures no half-recorded expense corrupts member balances.
4. **How do you calculate who owes whom?**
   - `expenses.paid_by` tracks who fronted the money; `expense_splits` tracks each member's `owed_amount` vs. `paid_amount` (`balance_due = owed_amount - paid_amount`).
