-- ============================================================================
-- Tripster – Friends' Trip Planner and Management System
-- File: 03_queries.sql
-- Purpose: 22 Meaningful SQL Queries + 1 ACID Transaction (Part B Section 4)
-- ============================================================================

USE tripster_db;

-- ----------------------------------------------------------------------------
-- SECTION A: Basic SELECT, WHERE, ORDER BY, DISTINCT (Queries 1–4)
-- ----------------------------------------------------------------------------

-- Q1. Basic SELECT: List all registered users and their UPI IDs
SELECT user_id, full_name, email, phone, upi_id
FROM users;

-- Q2. WHERE + ORDER BY: Find all Upcoming or Ongoing trips sorted by start date
SELECT trip_id, trip_name, start_date, end_date, estimated_budget, trip_status
FROM trips
WHERE trip_status IN ('Planned', 'Ongoing')
ORDER BY start_date ASC;

-- Q3. DISTINCT: List unique destination categories available in the catalog
SELECT DISTINCT category
FROM destinations
ORDER BY category;

-- Q4. WHERE + ORDER BY: Show all pending or partial expense splits ordered by owed amount
SELECT split_id, expense_id, user_id, owed_amount, paid_amount,
       (owed_amount - paid_amount) AS pending_balance, settlement_status
FROM expense_splits
WHERE settlement_status IN ('Pending', 'Partial')
ORDER BY pending_balance DESC;

-- ----------------------------------------------------------------------------
-- SECTION B: Aggregate Functions — COUNT, SUM, AVG, MIN, MAX (Queries 5–8)
-- ----------------------------------------------------------------------------

-- Q5. COUNT & SUM: Overall system totals for trips and total estimated budgets
SELECT COUNT(*) AS total_trips,
       SUM(estimated_budget) AS combined_budgets
FROM trips;

-- Q6. SUM, AVG, MIN, MAX: Summary statistics of all shared expenses
SELECT COUNT(*) AS total_expenses,
       SUM(amount) AS total_spent,
       ROUND(AVG(amount), 2) AS avg_expense,
       MIN(amount) AS smallest_expense,
       MAX(amount) AS largest_expense
FROM expenses;

-- Q7. AVG & COUNT: Average trip rating across all submitted reviews
SELECT COUNT(review_rating) AS total_reviews,
       ROUND(AVG(review_rating), 2) AS avg_rating,
       MIN(review_rating) AS lowest_rating,
       MAX(review_rating) AS highest_rating
FROM trip_members
WHERE review_rating IS NOT NULL;

-- Q8. SUM: Total confirmed booking cost split by booking type
SELECT booking_type,
       COUNT(*) AS booking_count,
       SUM(total_cost) AS total_booking_cost
FROM bookings
WHERE booking_status = 'Confirmed'
GROUP BY booking_type;

-- ----------------------------------------------------------------------------
-- SECTION C: GROUP BY and HAVING (Queries 9–11)
-- ----------------------------------------------------------------------------

-- Q9. GROUP BY + HAVING: Trips with total actual expenditure greater than 20,000
SELECT t.trip_id, t.trip_name,
       COUNT(e.expense_id) AS expense_count,
       SUM(e.amount) AS total_expenditure
FROM trips t
JOIN expenses e ON t.trip_id = e.trip_id
GROUP BY t.trip_id, t.trip_name
HAVING SUM(e.amount) > 20000;

-- Q10. GROUP BY + HAVING: Users participating in more than 2 trips (Accepted)
SELECT u.user_id, u.full_name,
       COUNT(tm.trip_id) AS trips_joined
FROM users u
JOIN trip_members tm ON u.user_id = tm.user_id
WHERE tm.invitation_status = 'Accepted'
GROUP BY u.user_id, u.full_name
HAVING COUNT(tm.trip_id) > 2;

-- Q11. GROUP BY + HAVING: Members who still owe more than 2,000 in unsettled splits
SELECT u.user_id, u.full_name,
       SUM(es.owed_amount - es.paid_amount) AS total_pending_owed
FROM users u
JOIN expense_splits es ON u.user_id = es.user_id
WHERE es.settlement_status <> 'Settled'
GROUP BY u.user_id, u.full_name
HAVING SUM(es.owed_amount - es.paid_amount) > 2000
ORDER BY total_pending_owed DESC;

-- ----------------------------------------------------------------------------
-- SECTION D: INNER JOIN, LEFT JOIN & Multi-Table Joins (Queries 12–16)
-- ----------------------------------------------------------------------------

-- Q12. INNER JOIN (3 tables): Full destination route for each trip in visit order
SELECT t.trip_name, td.visit_order, d.city, d.state_or_country,
       td.arrival_date, td.departure_date, td.notes
FROM trips t
INNER JOIN trip_destinations td ON t.trip_id = td.trip_id
INNER JOIN destinations d ON td.destination_id = d.destination_id
ORDER BY t.trip_id, td.visit_order;

-- Q13. LEFT JOIN (2 tables): All trips and their actual expenditure (including trips with 0 expenses)
SELECT t.trip_id, t.trip_name, t.trip_status, t.estimated_budget,
       COALESCE(SUM(e.amount), 0.00) AS actual_spent,
       (t.estimated_budget - COALESCE(SUM(e.amount), 0.00)) AS remaining_budget
FROM trips t
LEFT JOIN expenses e ON t.trip_id = e.trip_id
GROUP BY t.trip_id, t.trip_name, t.trip_status, t.estimated_budget
ORDER BY t.trip_id;

-- Q14. Multi-Table JOIN (3 tables): Itinerary schedule with trip name and destination city
SELECT t.trip_name, d.city, ia.activity_date, ia.start_time,
       ia.activity_title, ia.estimated_cost, ia.status
FROM itinerary_activities ia
INNER JOIN trips t ON ia.trip_id = t.trip_id
INNER JOIN destinations d ON ia.destination_id = d.destination_id
ORDER BY ia.activity_date, ia.start_time;

-- Q15. Multi-Table JOIN (4 tables): Who paid vs. who owes for every unsettled split
SELECT t.trip_name,
       e.title AS expense_title,
       payer.full_name AS paid_by,
       debtor.full_name AS owes_member,
       es.owed_amount,
       es.paid_amount,
       (es.owed_amount - es.paid_amount) AS balance_due,
       es.settlement_status
FROM expense_splits es
INNER JOIN expenses e ON es.expense_id = e.expense_id
INNER JOIN trips t ON e.trip_id = t.trip_id
INNER JOIN users payer ON e.paid_by = payer.user_id
INNER JOIN users debtor ON es.user_id = debtor.user_id
WHERE es.settlement_status <> 'Settled'
ORDER BY t.trip_id, balance_due DESC;

-- Q16. Multi-Table JOIN (3 tables): Travel history & reviews for completed trips
SELECT t.trip_name, u.full_name AS reviewer, tm.role,
       tm.review_rating, tm.review_comment, tm.reviewed_at
FROM trip_members tm
INNER JOIN trips t ON tm.trip_id = t.trip_id
INNER JOIN users u ON tm.user_id = u.user_id
WHERE t.trip_status = 'Completed' AND tm.review_rating IS NOT NULL
ORDER BY t.trip_id, tm.review_rating DESC;

-- ----------------------------------------------------------------------------
-- SECTION E: Subqueries (Queries 17–19)
-- ----------------------------------------------------------------------------

-- Q17. Scalar Subquery: Expenses that are above the overall average expense amount
SELECT e.expense_id, t.trip_name, e.title, e.category, e.amount
FROM expenses e
JOIN trips t ON e.trip_id = t.trip_id
WHERE e.amount > (SELECT AVG(amount) FROM expenses)
ORDER BY e.amount DESC;

-- Q18. IN Subquery: Users who have never organized a trip (only joined as Members)
SELECT user_id, full_name, email
FROM users
WHERE user_id NOT IN (SELECT DISTINCT created_by FROM trips);

-- Q19. Correlated / EXISTS Subquery: Trips that still have at least one pending/partial split
SELECT t.trip_id, t.trip_name, t.trip_status
FROM trips t
WHERE EXISTS (
    SELECT 1
    FROM expenses e
    JOIN expense_splits es ON e.expense_id = es.expense_id
    WHERE e.trip_id = t.trip_id
      AND es.settlement_status IN ('Pending', 'Partial')
);

-- ----------------------------------------------------------------------------
-- SECTION F: UPDATE and DELETE Operations (Queries 20–22)
-- ----------------------------------------------------------------------------

-- Q20. UPDATE: Accept a pending trip invitation (Ananya accepts Himachal Winter Circuit)
UPDATE trip_members
SET invitation_status = 'Accepted',
    joined_at = NOW()
WHERE trip_id = 2 AND user_id = 7 AND invitation_status = 'Pending';

-- Q21. UPDATE: Settle Rohan's remaining balance on Expense #3 (Curlies & Thalassa Dinners)
UPDATE expense_splits
SET paid_amount = owed_amount,
    settlement_status = 'Settled',
    settled_at = NOW()
WHERE expense_id = 3 AND user_id = 4;

-- Q22. DELETE: Remove a skipped/cancelled itinerary activity safely
DELETE FROM itinerary_activities
WHERE activity_id = 8 AND status = 'Planned';

-- ----------------------------------------------------------------------------
-- SECTION G: Meaningful ACID Transaction (Expense + Splits Atomicity)
-- ----------------------------------------------------------------------------
-- Demonstrates atomicity: inserting a shared expense AND its member splits
-- together so neither is saved without the other.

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
