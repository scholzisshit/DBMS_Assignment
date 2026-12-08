# Tripster – Friends' Trip Planner and Management System
**Complete DBMS Project Documentation & Submission Report**

---

## 1. Project Description and Objectives

### 1.1 Overview
**Tripster** is a relational database management system and web application designed to help groups of friends plan trips collaboratively, invite members, select multiple destinations, organize day-by-day travel itineraries, manage hotel and transportation bookings, split shared expenses, and settle pending balances.

### 1.2 Objectives
- Design a clean, anomaly-free **Third Normal Form (3NF)** MySQL database within the **7–9 table** guideline (9 tables).
- Properly model **1:1**, **1:N**, and **M:N** relationships (one user participating in multiple trips, one trip covering multiple destinations, and expenses shared among multiple members).
- Enforce data integrity and business rules at the database level using `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL`, `ENUM`, and `CHECK` constraints.
- Demonstrate practical SQL proficiency across **22 queries** (`SELECT`, `WHERE`, `ORDER BY`, `DISTINCT`, aggregates, `GROUP BY`/`HAVING`, multi-table `JOIN`s, subqueries, `UPDATE`, `DELETE`) and an **ACID Transaction**.
- Connect a functional **Node.js + Express + MySQL** web application (`grid-daily.html`) to the live database without hardcoded data.

---

## 2. ER Diagram (MySQL Workbench)

Reverse-engineered from `tripster_db` using **MySQL Workbench**:

![Tripster ER Diagram](./tripster_er_diagram.png)

### Key Relationships
- **One-to-Many (1:N):**
  - `users (1) → trips (N)` (`created_by`)
  - `users (1) → bookings (N)` (`booked_by`)
  - `users (1) → expenses (N)` (`paid_by`)
  - `trips (1) → itinerary_activities (N)`, `bookings (N)`, `expenses (N)`
  - `expenses (1) → expense_splits (N)`
- **Many-to-Many (M:N) resolved via Junction Tables:**
  - `trips ↔ destinations` resolved via `trip_destinations`
  - `trips ↔ users` resolved via `trip_members` (with invitation status & trip review)
  - `expenses ↔ users` resolved via `expense_splits` (with owed/paid amounts & settlement status)
- **Optional 1:1 / 1:N:**
  - `bookings (1) → expenses (0..N)` via nullable `booking_id`

---

## 3. Database Schema & Table Structure (9 Tables)

| # | Table | Primary Key | Foreign Keys | Purpose |
|---|---|---|---|---|
| 1 | `users` | `user_id` | — | Stores friend profiles, contact info, and UPI IDs |
| 2 | `trips` | `trip_id` | `created_by → users` | Core trip metadata, dates, budget, and status |
| 3 | `destinations` | `destination_id` | — | Master catalog of cities, states/countries, and categories |
| 4 | `trip_destinations` | `trip_dest_id` | `trip_id → trips`, `destination_id → destinations` | Maps multiple destinations to a trip with visit order & dates |
| 5 | `trip_members` | `member_id` | `trip_id → trips`, `user_id → users` | Tracks trip membership, invitations, and 1 review per member |
| 6 | `itinerary_activities` | `activity_id` | `trip_id → trips`, `destination_id → destinations` | Day-by-day planned activities and estimated costs |
| 7 | `bookings` | `booking_id` | `trip_id → trips`, `booked_by → users` | Hotel (`Accommodation`) and travel (`Transport`) bookings |
| 8 | `expenses` | `expense_id` | `trip_id → trips`, `paid_by → users`, `booking_id → bookings` | Shared expenses paid by a friend during a trip |
| 9 | `expense_splits` | `split_id` | `expense_id → expenses`, `user_id → users` | Individual member shares, paid amounts, and settlement status |

---

## 4. Normalization Up to Third Normal Form (3NF)

### 4.1 First Normal Form (1NF)
- **Requirement:** Atomic values in every column; no repeating groups; unique primary key per table.
- **Application:** Multi-valued attributes like destination lists (`"Goa, Gokarna"`) or friend lists are not stored inside `trips`. Instead, they are decomposed into atomic rows in `trip_destinations` and `trip_members`. Similarly, individual shares of an expense are stored as atomic rows in `expense_splits`.

### 4.2 Second Normal Form (2NF)
- **Requirement:** Must be in 1NF, and every non-key attribute must be **fully functionally dependent** on the entire primary key (no partial dependencies).
- **Application:**
  - Every table has a single-column surrogate PK (`trip_dest_id`, `member_id`, `split_id`, etc.) paired with composite `UNIQUE` keys (`UNIQUE(trip_id, user_id)`).
  - Destination details (`city`, `state_or_country`, `category`) depend only on `destination_id`, not on `trip_id` — so they reside in `destinations`, not `trip_destinations`.
  - User details (`full_name`, `email`, `upi_id`) depend only on `user_id`, not on `trip_id` — so they reside in `users`, not `trip_members`.

### 4.3 Third Normal Form (3NF)
- **Requirement:** Must be in 2NF, and **no transitive dependencies** (`Non-Key → Non-Key`).
- **Functional Dependencies (FDs):**
  - `users`: `user_id → {full_name, email, phone, upi_id, created_at}`, `email → user_id`
  - `trips`: `trip_id → {trip_name, description, start_date, end_date, estimated_budget, trip_status, created_by}`
  - `destinations`: `destination_id → {city, state_or_country, category}`
  - `trip_destinations`: `trip_dest_id → {trip_id, destination_id, arrival_date, departure_date, visit_order, notes}`
  - `trip_members`: `member_id → {trip_id, user_id, role, invitation_status, joined_at, review_rating, review_comment, reviewed_at}`
  - `itinerary_activities`: `activity_id → {trip_id, destination_id, activity_title, activity_date, start_time, estimated_cost, status}`
  - `bookings`: `booking_id → {trip_id, booked_by, booking_type, provider_name, reference_code, check_in_or_depart, check_out_or_arrive, total_cost, booking_status}`
  - `expenses`: `expense_id → {trip_id, paid_by, booking_id, title, category, amount, expense_date}`
  - `expense_splits`: `split_id → {expense_id, user_id, owed_amount, paid_amount, settlement_status, settled_at}`
- **Transitive Dependencies Eliminated:**
  - `trips` does not store `organizer_name` or `organizer_phone` (which depend on `created_by → users.user_id`).
  - `expenses` does not store `payer_upi_id` (which depends on `paid_by → users.user_id`).
  - `expense_splits` does not store `trip_id` or `paid_by` (which depend on `expense_id → expenses.expense_id`).

### 4.4 Anomaly Prevention
- **Insertion Anomaly:** New users or destinations can be added independently before any trip is created.
- **Update Anomaly:** Updating a user's phone or `upi_id` updates a single row in `users`, reflected everywhere via foreign key joins.
- **Deletion Anomaly:** Deleting an itinerary activity or trip does not delete master `users` or `destinations` records.

---

## 5. MySQL Database Creation Script (`01_schema.sql`)

> Full script saved at [sql/01_schema.sql](../sql/01_schema.sql) and seed data at [sql/02_seed_data.sql](../sql/02_seed_data.sql).

```sql
DROP DATABASE IF EXISTS tripster_db;
CREATE DATABASE tripster_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE tripster_db;

CREATE TABLE users (
    user_id     INT AUTO_INCREMENT PRIMARY KEY,
    full_name   VARCHAR(100) NOT NULL,
    email       VARCHAR(120) NOT NULL UNIQUE,
    phone       VARCHAR(20)  NOT NULL,
    upi_id      VARCHAR(80)  NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE trips (
    trip_id          INT AUTO_INCREMENT PRIMARY KEY,
    trip_name        VARCHAR(120) NOT NULL,
    description      TEXT         NULL,
    start_date       DATE         NOT NULL,
    end_date         DATE         NOT NULL,
    estimated_budget DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    trip_status      ENUM('Planned', 'Ongoing', 'Completed', 'Cancelled') NOT NULL DEFAULT 'Planned',
    created_by       INT          NOT NULL,
    created_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_trips_creator FOREIGN KEY (created_by) REFERENCES users(user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_trip_dates  CHECK (end_date >= start_date),
    CONSTRAINT chk_trip_budget CHECK (estimated_budget >= 0)
);

CREATE TABLE destinations (
    destination_id   INT AUTO_INCREMENT PRIMARY KEY,
    city             VARCHAR(80) NOT NULL,
    state_or_country VARCHAR(80) NOT NULL,
    category         ENUM('Beach', 'Hill Station', 'Heritage', 'Adventure', 'City', 'Wildlife') NOT NULL,
    CONSTRAINT uq_destination UNIQUE (city, state_or_country)
);

CREATE TABLE trip_destinations (
    trip_dest_id   INT AUTO_INCREMENT PRIMARY KEY,
    trip_id        INT  NOT NULL,
    destination_id INT  NOT NULL,
    arrival_date   DATE NOT NULL,
    departure_date DATE NOT NULL,
    visit_order    INT  NOT NULL DEFAULT 1,
    notes          VARCHAR(255) NULL,
    CONSTRAINT fk_td_trip FOREIGN KEY (trip_id) REFERENCES trips(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_td_dest FOREIGN KEY (destination_id) REFERENCES destinations(destination_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT uq_trip_dest_order UNIQUE (trip_id, destination_id, visit_order),
    CONSTRAINT chk_td_dates CHECK (departure_date >= arrival_date)
);

CREATE TABLE trip_members (
    member_id         INT AUTO_INCREMENT PRIMARY KEY,
    trip_id           INT NOT NULL,
    user_id           INT NOT NULL,
    role              ENUM('Organizer', 'Member') NOT NULL DEFAULT 'Member',
    invitation_status ENUM('Pending', 'Accepted', 'Declined') NOT NULL DEFAULT 'Pending',
    joined_at         DATETIME NULL,
    review_rating     TINYINT NULL,
    review_comment    TEXT NULL,
    reviewed_at       DATETIME NULL,
    CONSTRAINT fk_tm_trip FOREIGN KEY (trip_id) REFERENCES trips(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_tm_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT uq_trip_member UNIQUE (trip_id, user_id),
    CONSTRAINT chk_review_rating CHECK (review_rating IS NULL OR (review_rating BETWEEN 1 AND 5))
);

CREATE TABLE itinerary_activities (
    activity_id    INT AUTO_INCREMENT PRIMARY KEY,
    trip_id        INT NOT NULL,
    destination_id INT NOT NULL,
    activity_title VARCHAR(140) NOT NULL,
    activity_date  DATE NOT NULL,
    start_time     TIME NULL,
    estimated_cost DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    status         ENUM('Planned', 'Done', 'Skipped') NOT NULL DEFAULT 'Planned',
    CONSTRAINT fk_act_trip FOREIGN KEY (trip_id) REFERENCES trips(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_act_dest FOREIGN KEY (destination_id) REFERENCES destinations(destination_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_act_cost CHECK (estimated_cost >= 0)
);

CREATE TABLE bookings (
    booking_id          INT AUTO_INCREMENT PRIMARY KEY,
    trip_id             INT NOT NULL,
    booked_by           INT NOT NULL,
    booking_type        ENUM('Accommodation', 'Transport') NOT NULL,
    provider_name       VARCHAR(120) NOT NULL,
    reference_code      VARCHAR(60)  NULL,
    check_in_or_depart  DATETIME NOT NULL,
    check_out_or_arrive DATETIME NOT NULL,
    total_cost          DECIMAL(10,2) NOT NULL,
    booking_status      ENUM('Confirmed', 'Pending', 'Cancelled') NOT NULL DEFAULT 'Confirmed',
    CONSTRAINT fk_book_trip FOREIGN KEY (trip_id) REFERENCES trips(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_book_user FOREIGN KEY (booked_by) REFERENCES users(user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_book_dates CHECK (check_out_or_arrive >= check_in_or_depart),
    CONSTRAINT chk_book_cost  CHECK (total_cost >= 0)
);

CREATE TABLE expenses (
    expense_id   INT AUTO_INCREMENT PRIMARY KEY,
    trip_id      INT NOT NULL,
    paid_by      INT NOT NULL,
    booking_id   INT NULL,
    title        VARCHAR(140) NOT NULL,
    category     ENUM('Accommodation', 'Transport', 'Food', 'Activities', 'Misc') NOT NULL,
    amount       DECIMAL(10,2) NOT NULL,
    expense_date DATE NOT NULL,
    CONSTRAINT fk_exp_trip FOREIGN KEY (trip_id) REFERENCES trips(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_exp_payer FOREIGN KEY (paid_by) REFERENCES users(user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_exp_booking FOREIGN KEY (booking_id) REFERENCES bookings(booking_id) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_exp_amount CHECK (amount > 0)
);

CREATE TABLE expense_splits (
    split_id          INT AUTO_INCREMENT PRIMARY KEY,
    expense_id        INT NOT NULL,
    user_id           INT NOT NULL,
    owed_amount       DECIMAL(10,2) NOT NULL,
    paid_amount       DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    settlement_status ENUM('Pending', 'Partial', 'Settled') NOT NULL DEFAULT 'Pending',
    settled_at        DATETIME NULL,
    CONSTRAINT fk_split_expense FOREIGN KEY (expense_id) REFERENCES expenses(expense_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_split_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT uq_expense_user UNIQUE (expense_id, user_id),
    CONSTRAINT chk_split_amounts CHECK (owed_amount >= 0 AND paid_amount >= 0 AND paid_amount <= owed_amount)
);
```

---

## 6. SQL Queries & Outputs (`03_queries.sql`)

### Q1. Basic SELECT — List all registered users and their UPI IDs
```sql
SELECT user_id, full_name, email, phone, upi_id FROM users;
```
| user_id | full_name | email | phone | upi_id |
|---|---|---|---|---|
| 1 | Nitish Sharma | nitish@tripster.in | 9876543210 | nitish@okaxis |
| 2 | Aarav Mehta | aarav@tripster.in | 9876543211 | aarav@okicici |
| 3 | Diya Nair | diya@tripster.in | 9876543212 | diya@ybl |
| 4 | Rohan Verma | rohan@tripster.in | 9876543213 | rohan@paytm |
| 5 | Sneha Kulkarni | sneha@tripster.in | 9876543214 | sneha@okhdfcbank |
| 6 | Kabir Joshi | kabir@tripster.in | 9876543215 | kabir@ibl |
| 7 | Ananya Rao | ananya@tripster.in | 9876543216 | ananya@okaxis |

### Q2. WHERE + ORDER BY — Upcoming or Ongoing trips sorted by start date
```sql
SELECT trip_id, trip_name, start_date, end_date, estimated_budget, trip_status
FROM trips
WHERE trip_status IN ('Planned', 'Ongoing')
ORDER BY start_date ASC;
```
| trip_id | trip_name | start_date | end_date | estimated_budget | trip_status |
|---|---|---|---|---|---|
| 2 | Himachal Winter Circuit | 2026-12-05 | 2026-12-11 | 60000.00 | Ongoing |
| 3 | Rajasthan Royal Loop | 2027-01-18 | 2027-01-24 | 55000.00 | Planned |

### Q3. DISTINCT — Unique destination categories
```sql
SELECT DISTINCT category FROM destinations ORDER BY category;
```
| category |
|---|
| Adventure |
| Beach |
| Heritage |
| Hill Station |

### Q4. WHERE + ORDER BY — Pending/Partial expense splits ordered by balance
```sql
SELECT split_id, expense_id, user_id, owed_amount, paid_amount,
       (owed_amount - paid_amount) AS pending_balance, settlement_status
FROM expense_splits
WHERE settlement_status IN ('Pending', 'Partial')
ORDER BY pending_balance DESC;
```
| split_id | expense_id | user_id | owed_amount | paid_amount | pending_balance | settlement_status |
|---|---|---|---|---|---|---|
| 18 | 5 | 1 | 4500.00 | 0.00 | 4500.00 | Pending |
| 20 | 5 | 6 | 4500.00 | 0.00 | 4500.00 | Pending |
| 22 | 6 | 2 | 2800.00 | 0.00 | 2800.00 | Pending |
| 23 | 6 | 5 | 2800.00 | 0.00 | 2800.00 | Pending |
| 24 | 6 | 6 | 2800.00 | 0.00 | 2800.00 | Pending |
| 19 | 5 | 5 | 4500.00 | 2000.00 | 2500.00 | Partial |
| 26 | 7 | 1 | 1600.00 | 0.00 | 1600.00 | Pending |
| 27 | 7 | 2 | 1600.00 | 0.00 | 1600.00 | Pending |
| 28 | 7 | 6 | 1600.00 | 0.00 | 1600.00 | Pending |
| 12 | 3 | 4 | 2100.00 | 1000.00 | 1100.00 | Partial |
| 30 | 8 | 1 | 1100.00 | 0.00 | 1100.00 | Pending |
| 31 | 8 | 2 | 1100.00 | 0.00 | 1100.00 | Pending |
| 32 | 8 | 5 | 1100.00 | 0.00 | 1100.00 | Pending |

### Q5. COUNT & SUM — Total trips and combined estimated budgets
```sql
SELECT COUNT(*) AS total_trips, SUM(estimated_budget) AS combined_budgets FROM trips;
```
| total_trips | combined_budgets |
|---|---|
| 4 | 184000.00 |

### Q6. SUM, AVG, MIN, MAX — Expense summary statistics
```sql
SELECT COUNT(*) AS total_expenses, SUM(amount) AS total_spent,
       ROUND(AVG(amount), 2) AS avg_expense,
       MIN(amount) AS smallest_expense, MAX(amount) AS largest_expense
FROM expenses;
```
| total_expenses | total_spent | avg_expense | smallest_expense | largest_expense |
|---|---|---|---|---|
| 10 | 98200.00 | 9820.00 | 4400.00 | 18000.00 |

### Q7. AVG, COUNT, MIN, MAX — Trip review ratings
```sql
SELECT COUNT(review_rating) AS total_reviews, ROUND(AVG(review_rating), 2) AS avg_rating,
       MIN(review_rating) AS lowest_rating, MAX(review_rating) AS highest_rating
FROM trip_members WHERE review_rating IS NOT NULL;
```
| total_reviews | avg_rating | lowest_rating | highest_rating |
|---|---|---|---|
| 7 | 4.57 | 4 | 5 |

### Q8. SUM + GROUP BY — Confirmed booking costs by type
```sql
SELECT booking_type, COUNT(*) AS booking_count, SUM(total_cost) AS total_booking_cost
FROM bookings WHERE booking_status = 'Confirmed' GROUP BY booking_type;
```
| booking_type | booking_count | total_booking_cost |
|---|---|---|
| Accommodation | 3 | 43600.00 |
| Transport | 3 | 29100.00 |

### Q9. GROUP BY + HAVING — Trips with total expenditure > 20,000
```sql
SELECT t.trip_id, t.trip_name, COUNT(e.expense_id) AS expense_count, SUM(e.amount) AS total_expenditure
FROM trips t JOIN expenses e ON t.trip_id = e.trip_id
GROUP BY t.trip_id, t.trip_name HAVING SUM(e.amount) > 20000;
```
| trip_id | trip_name | expense_count | total_expenditure |
|---|---|---|---|
| 1 | Goa & Gokarna Escape | 4 | 39600.00 |
| 2 | Himachal Winter Circuit | 4 | 40000.00 |

### Q10. GROUP BY + HAVING — Users participating in > 2 trips
```sql
SELECT u.user_id, u.full_name, COUNT(tm.trip_id) AS trips_joined
FROM users u JOIN trip_members tm ON u.user_id = tm.user_id
WHERE tm.invitation_status = 'Accepted'
GROUP BY u.user_id, u.full_name HAVING COUNT(tm.trip_id) > 2;
```
| user_id | full_name | trips_joined |
|---|---|---|
| 1 | Nitish Sharma | 4 |
| 3 | Diya Nair | 3 |

### Q11. GROUP BY + HAVING — Members owing > 2,000 in unsettled splits
```sql
SELECT u.user_id, u.full_name, SUM(es.owed_amount - es.paid_amount) AS total_pending_owed
FROM users u JOIN expense_splits es ON u.user_id = es.user_id
WHERE es.settlement_status <> 'Settled'
GROUP BY u.user_id, u.full_name HAVING SUM(es.owed_amount - es.paid_amount) > 2000
ORDER BY total_pending_owed DESC;
```
| user_id | full_name | total_pending_owed |
|---|---|---|
| 6 | Kabir Joshi | 8900.00 |
| 1 | Nitish Sharma | 7200.00 |
| 5 | Sneha Kulkarni | 6400.00 |
| 2 | Aarav Mehta | 5500.00 |

### Q12. INNER JOIN (3 Tables) — Full destination route per trip
```sql
SELECT t.trip_name, td.visit_order, d.city, d.state_or_country, td.arrival_date, td.departure_date
FROM trips t
INNER JOIN trip_destinations td ON t.trip_id = td.trip_id
INNER JOIN destinations d ON td.destination_id = d.destination_id
ORDER BY t.trip_id, td.visit_order;
```
| trip_name | visit_order | city | state_or_country | arrival_date | departure_date |
|---|---|---|---|---|---|
| Goa & Gokarna Escape | 1 | North Goa | Goa, India | 2026-10-10 | 2026-10-13 |
| Goa & Gokarna Escape | 2 | Gokarna | Karnataka, India | 2026-10-13 | 2026-10-15 |
| Himachal Winter Circuit | 1 | Manali | Himachal Pradesh, India | 2026-12-05 | 2026-12-08 |
| Himachal Winter Circuit | 2 | Kasol | Himachal Pradesh, India | 2026-12-08 | 2026-12-11 |
| Rajasthan Royal Loop | 1 | Jaipur | Rajasthan, India | 2027-01-18 | 2027-01-21 |
| Rajasthan Royal Loop | 2 | Udaipur | Rajasthan, India | 2027-01-21 | 2027-01-24 |
| Coorg & Chikmagalur Drive | 1 | Coorg | Karnataka, India | 2026-08-14 | 2026-08-16 |
| Coorg & Chikmagalur Drive | 2 | Chikmagalur | Karnataka, India | 2026-08-16 | 2026-08-17 |

### Q13. LEFT JOIN — All trips with actual vs. remaining budget
```sql
SELECT t.trip_id, t.trip_name, t.trip_status, t.estimated_budget,
       COALESCE(SUM(e.amount), 0.00) AS actual_spent,
       (t.estimated_budget - COALESCE(SUM(e.amount), 0.00)) AS remaining_budget
FROM trips t LEFT JOIN expenses e ON t.trip_id = e.trip_id
GROUP BY t.trip_id, t.trip_name, t.trip_status, t.estimated_budget
ORDER BY t.trip_id;
```
| trip_id | trip_name | trip_status | estimated_budget | actual_spent | remaining_budget |
|---|---|---|---|---|---|
| 1 | Goa & Gokarna Escape | Completed | 45000.00 | 39600.00 | 5400.00 |
| 2 | Himachal Winter Circuit | Ongoing | 60000.00 | 40000.00 | 20000.00 |
| 3 | Rajasthan Royal Loop | Planned | 55000.00 | 0.00 | 55000.00 |
| 4 | Coorg & Chikmagalur Drive | Completed | 24000.00 | 18600.00 | 5400.00 |

### Q14. Multi-Table JOIN (3 Tables) — Itinerary schedule
```sql
SELECT t.trip_name, d.city, ia.activity_date, ia.start_time, ia.activity_title, ia.estimated_cost, ia.status
FROM itinerary_activities ia
INNER JOIN trips t ON ia.trip_id = t.trip_id
INNER JOIN destinations d ON ia.destination_id = d.destination_id
ORDER BY ia.activity_date, ia.start_time;
```
*(Returns all 10 scheduled activities chronologically across Coorg, Goa, Gokarna, Manali, Kasol, Jaipur, and Udaipur.)*

### Q15. Multi-Table JOIN (4 Tables) — Who paid vs. who owes for unsettled splits
```sql
SELECT t.trip_name, e.title AS expense_title, payer.full_name AS paid_by,
       debtor.full_name AS owes_member, (es.owed_amount - es.paid_amount) AS balance_due, es.settlement_status
FROM expense_splits es
INNER JOIN expenses e ON es.expense_id = e.expense_id
INNER JOIN trips t ON e.trip_id = t.trip_id
INNER JOIN users payer ON e.paid_by = payer.user_id
INNER JOIN users debtor ON es.user_id = debtor.user_id
WHERE es.settlement_status <> 'Settled'
ORDER BY t.trip_id, balance_due DESC;
```
*(Returns all 13 unsettled splits across Goa & Himachal, matching Q4 with full friend & trip names.)*

### Q16. Multi-Table JOIN (3 Tables) — Travel history & reviews for completed trips
```sql
SELECT t.trip_name, u.full_name AS reviewer, tm.role, tm.review_rating, tm.review_comment
FROM trip_members tm
INNER JOIN trips t ON tm.trip_id = t.trip_id
INNER JOIN users u ON tm.user_id = u.user_id
WHERE t.trip_status = 'Completed' AND tm.review_rating IS NOT NULL
ORDER BY t.trip_id, tm.review_rating DESC;
```
*(Returns all 7 submitted reviews from Goa & Gokarna Escape and Coorg & Chikmagalur Drive.)*

### Q17. Scalar Subquery — Expenses above the overall average (9,820.00)
```sql
SELECT e.expense_id, t.trip_name, e.title, e.category, e.amount
FROM expenses e JOIN trips t ON e.trip_id = t.trip_id
WHERE e.amount > (SELECT AVG(amount) FROM expenses)
ORDER BY e.amount DESC;
```
| expense_id | trip_name | title | category | amount |
|---|---|---|---|---|
| 5 | Himachal Winter Circuit | Manali & Kasol Hostels (4 pax) | Accommodation | 18000.00 |
| 1 | Goa & Gokarna Escape | Goa & Gokarna Stays (4 pax) | Accommodation | 16000.00 |
| 6 | Himachal Winter Circuit | Volvo Tickets Roundtrip | Transport | 11200.00 |
| 2 | Goa & Gokarna Escape | Bus & Scooter Rentals | Transport | 10400.00 |

### Q18. IN Subquery — Users who have never organized a trip
```sql
SELECT user_id, full_name, email FROM users
WHERE user_id NOT IN (SELECT DISTINCT created_by FROM trips);
```
| user_id | full_name | email |
|---|---|---|
| 4 | Rohan Verma | rohan@tripster.in |
| 5 | Sneha Kulkarni | sneha@tripster.in |
| 6 | Kabir Joshi | kabir@tripster.in |
| 7 | Ananya Rao | ananya@tripster.in |

### Q19. EXISTS Subquery — Trips with at least one unsettled split
```sql
SELECT t.trip_id, t.trip_name, t.trip_status FROM trips t
WHERE EXISTS (
    SELECT 1 FROM expenses e
    JOIN expense_splits es ON e.expense_id = es.expense_id
    WHERE e.trip_id = t.trip_id AND es.settlement_status IN ('Pending', 'Partial')
);
```
| trip_id | trip_name | trip_status |
|---|---|---|
| 1 | Goa & Gokarna Escape | Completed |
| 2 | Himachal Winter Circuit | Ongoing |

### Q20–Q22. UPDATE and DELETE Operations
```sql
-- Q20: Ananya accepts Himachal Winter Circuit invitation (1 row affected)
UPDATE trip_members SET invitation_status = 'Accepted', joined_at = NOW()
WHERE trip_id = 2 AND user_id = 7 AND invitation_status = 'Pending';

-- Q21: Rohan settles remaining balance on Expense #3 (1 row affected)
UPDATE expense_splits SET paid_amount = owed_amount, settlement_status = 'Settled', settled_at = NOW()
WHERE expense_id = 3 AND user_id = 4;

-- Q22: Delete cancelled/planned activity #8 (1 row affected)
DELETE FROM itinerary_activities WHERE activity_id = 8 AND status = 'Planned';
```

### ACID Transaction — Atomic Expense + Splits Insertion
```sql
START TRANSACTION;

INSERT INTO expenses (trip_id, paid_by, booking_id, title, category, amount, expense_date)
VALUES (2, 1, NULL, 'Atal Tunnel Taxi & Snow Boots', 'Transport', 4000.00, '2026-12-07');

SET @new_exp_id = LAST_INSERT_ID();

INSERT INTO expense_splits (expense_id, user_id, owed_amount, paid_amount, settlement_status, settled_at) VALUES
(@new_exp_id, 1, 1000.00, 1000.00, 'Settled', NOW()),
(@new_exp_id, 2, 1000.00,    0.00, 'Pending', NULL),
(@new_exp_id, 5, 1000.00,    0.00, 'Pending', NULL),
(@new_exp_id, 6, 1000.00,    0.00, 'Pending', NULL);

COMMIT;
```
**Output:** `1 row(s) affected` in `expenses` + `4 row(s) affected` in `expense_splits`, committed atomically.

---

## 7. Working Application Architecture
- **Backend:** [server.js](../server.js) & [db.js](../db.js) (Node.js, Express, `mysql2/promise` connection pool).
- **Frontend:** [grid-daily.html](../grid-daily.html) served at `http://localhost:3000`.
- **Features:** Live CRUD for trips, friends, destinations, invitations, reviews, itinerary activities, bookings, ACID-transactional expense splitting, settlement tracking, search/filtering, embedded Workbench ER diagram, and live SQL preset query runner.
