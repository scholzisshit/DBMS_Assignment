-- ============================================================================
-- Tripster – Friends' Trip Planner and Management System
-- File: 02_seed_data.sql
-- Purpose: Realistic sample data demonstrating all relationships & features
-- ============================================================================

USE tripster_db;

-- 1. USERS (7 friends)
INSERT INTO users (full_name, email, phone, upi_id) VALUES
('Nitish Sharma',   'nitish@tripster.in',  '9876543210', 'nitish@okaxis'),
('Aarav Mehta',     'aarav@tripster.in',   '9876543211', 'aarav@okicici'),
('Diya Nair',       'diya@tripster.in',    '9876543212', 'diya@ybl'),
('Rohan Verma',     'rohan@tripster.in',   '9876543213', 'rohan@paytm'),
('Sneha Kulkarni',  'sneha@tripster.in',   '9876543214', 'sneha@okhdfcbank'),
('Kabir Joshi',     'kabir@tripster.in',   '9876543215', 'kabir@ibl'),
('Ananya Rao',      'ananya@tripster.in',  '9876543216', 'ananya@okaxis');

-- 2. TRIPS (4 trips across Completed, Ongoing, Planned)
INSERT INTO trips (trip_name, description, start_date, end_date, estimated_budget, trip_status, created_by) VALUES
('Goa & Gokarna Escape',     'Beach hopping, forts, and seafood along the Konkan coast.', '2026-10-10', '2026-10-15', 45000.00, 'Completed', 1),
('Himachal Winter Circuit',  'Snow trek in Manali followed by Kasol & Tosh cafes.',      '2026-12-05', '2026-12-11', 60000.00, 'Ongoing',   2),
('Rajasthan Royal Loop',     'Jaipur palaces, Jodhpur blue city, and Udaipur lakes.',    '2027-01-18', '2027-01-24', 55000.00, 'Planned',   3),
('Coorg & Chikmagalur Drive','Coffee estates, waterfalls, and weekend road trip.',       '2026-08-14', '2026-08-17', 24000.00, 'Completed', 1);

-- 3. DESTINATIONS (8 destinations)
INSERT INTO destinations (city, state_or_country, category) VALUES
('North Goa',    'Goa, India',              'Beach'),
('Gokarna',      'Karnataka, India',        'Beach'),
('Manali',       'Himachal Pradesh, India', 'Adventure'),
('Kasol',        'Himachal Pradesh, India', 'Hill Station'),
('Jaipur',       'Rajasthan, India',        'Heritage'),
('Udaipur',      'Rajasthan, India',        'Heritage'),
('Coorg',        'Karnataka, India',        'Hill Station'),
('Chikmagalur',  'Karnataka, India',        'Hill Station');

-- 4. TRIP_DESTINATIONS (Multiple destinations per trip)
INSERT INTO trip_destinations (trip_id, destination_id, arrival_date, departure_date, visit_order, notes) VALUES
(1, 1, '2026-10-10', '2026-10-13', 1, 'Anjuna & Vagator beach shacks'),
(1, 2, '2026-10-13', '2026-10-15', 2, 'Kudle Beach & Om Beach trek'),
(2, 3, '2026-12-05', '2026-12-08', 1, 'Solang Valley & Atal Tunnel'),
(2, 4, '2026-12-08', '2026-12-11', 2, 'Chalal riverside trail & Tosh'),
(3, 5, '2027-01-18', '2027-01-21', 1, 'Amer Fort & Hawa Mahal'),
(3, 6, '2027-01-21', '2027-01-24', 2, 'Lake Pichola & City Palace'),
(4, 7, '2026-08-14', '2026-08-16', 1, 'Abbey Falls & Dubare'),
(4, 8, '2026-08-16', '2026-08-17', 2, 'Mullayanagiri peak sunrise');

-- 5. TRIP_MEMBERS (Users in multiple trips + invitations + reviews on completed trips)
INSERT INTO trip_members (trip_id, user_id, role, invitation_status, joined_at, review_rating, review_comment, reviewed_at) VALUES
-- Trip 1: Goa & Gokarna (Completed)
(1, 1, 'Organizer', 'Accepted', '2026-09-15 10:00:00', 5, 'Best coastal road trip, Gokarna trek was unreal!', '2026-10-17 18:30:00'),
(1, 2, 'Member',    'Accepted', '2026-09-16 12:15:00', 4, 'Great vibe, slightly over budget on water sports.', '2026-10-18 11:00:00'),
(1, 3, 'Member',    'Accepted', '2026-09-16 14:40:00', 5, 'Loved the hostel near Kudle Beach.', '2026-10-17 20:05:00'),
(1, 4, 'Member',    'Accepted', '2026-09-17 09:20:00', 4, 'Scooter ride from Goa to Gokarna was epic.', '2026-10-19 09:10:00'),
(1, 5, 'Member',    'Declined', NULL, NULL, NULL, NULL),

-- Trip 2: Himachal Winter (Ongoing)
(2, 2, 'Organizer', 'Accepted', '2026-11-01 09:00:00', NULL, NULL, NULL),
(2, 1, 'Member',    'Accepted', '2026-11-02 15:30:00', NULL, NULL, NULL),
(2, 5, 'Member',    'Accepted', '2026-11-02 17:00:00', NULL, NULL, NULL),
(2, 6, 'Member',    'Accepted', '2026-11-03 11:10:00', NULL, NULL, NULL),
(2, 7, 'Member',    'Pending',  NULL, NULL, NULL, NULL),

-- Trip 3: Rajasthan Royal Loop (Planned)
(3, 3, 'Organizer', 'Accepted', '2026-11-25 18:00:00', NULL, NULL, NULL),
(3, 1, 'Member',    'Accepted', '2026-11-26 10:00:00', NULL, NULL, NULL),
(3, 4, 'Member',    'Pending',  NULL, NULL, NULL, NULL),
(3, 7, 'Member',    'Accepted', '2026-11-27 14:20:00', NULL, NULL, NULL),

-- Trip 4: Coorg & Chikmagalur (Completed)
(4, 1, 'Organizer', 'Accepted', '2026-08-01 08:30:00', 5, 'Misty coffee estates and great homestay food.', '2026-08-19 10:00:00'),
(4, 3, 'Member',    'Accepted', '2026-08-02 10:00:00', 5, 'Mullayanagiri sunrise was worth the 4 AM wake-up.', '2026-08-19 13:45:00'),
(4, 6, 'Member',    'Accepted', '2026-08-02 11:15:00', 4, 'Rainy drive was fun, roads were a bit foggy.', '2026-08-20 09:30:00');

-- 6. ITINERARY_ACTIVITIES
INSERT INTO itinerary_activities (trip_id, destination_id, activity_title, activity_date, start_time, estimated_cost, status) VALUES
(1, 1, 'Parasailing at Calangute Beach',    '2026-10-11', '10:30:00', 4800.00, 'Done'),
(1, 1, 'Chapora Fort Sunset & Dinner',      '2026-10-12', '17:00:00', 3200.00, 'Done'),
(1, 2, 'Gokarna Five-Beach Ridge Trek',     '2026-10-14', '07:00:00', 1200.00, 'Done'),
(2, 3, 'Solang Valley Skiing & Zipline',    '2026-12-06', '09:30:00', 6400.00, 'Done'),
(2, 3, 'Atal Tunnel & Sissu Snow Point',    '2026-12-07', '08:30:00', 4000.00, 'Planned'),
(2, 4, 'Chalal Forest Trail & Cafe Hopping','2026-12-09', '11:00:00', 2500.00, 'Planned'),
(3, 5, 'Amer Fort Elephant & Light Show',   '2027-01-19', '16:00:00', 3000.00, 'Planned'),
(3, 6, 'Lake Pichola Sunset Boat Ride',     '2027-01-22', '17:15:00', 2800.00, 'Planned'),
(4, 7, 'Dubare Elephant Camp & Rafting',    '2026-08-15', '09:00:00', 3600.00, 'Done'),
(4, 8, 'Mullayanagiri Peak Sunrise Trek',   '2026-08-17', '05:00:00', 600.00,  'Done');

-- 7. BOOKINGS (Accommodations + Transports)
INSERT INTO bookings (trip_id, booked_by, booking_type, provider_name, reference_code, check_in_or_depart, check_out_or_arrive, total_cost, booking_status) VALUES
(1, 1, 'Accommodation', 'Zostel North Goa & Kudle Villa', 'ZST-GOA-8821', '2026-10-10 13:00:00', '2026-10-15 11:00:00', 16000.00, 'Confirmed'),
(1, 2, 'Transport',     'VRL Sleeper Bus + Rental Scooters', 'VRL-4410',   '2026-10-09 21:00:00', '2026-10-15 22:30:00', 10400.00, 'Confirmed'),
(2, 2, 'Accommodation', 'The Hosteller Manali & Kasol',   'HST-HIM-9102', '2026-12-05 12:00:00', '2026-12-11 10:00:00', 18000.00, 'Confirmed'),
(2, 1, 'Transport',     'HRTC Volvo Semi-Sleeper',        'HRTC-7743',    '2026-12-04 19:30:00', '2026-12-12 07:00:00', 11200.00, 'Confirmed'),
(3, 3, 'Accommodation', 'Pearl Palace Heritage Jaipur',   'PPH-3301',     '2027-01-18 14:00:00', '2027-01-24 11:00:00', 21000.00, 'Pending'),
(4, 1, 'Accommodation', 'Silver Oak Coffee Homestay',     'SOC-1190',     '2026-08-14 13:00:00', '2026-08-17 11:00:00', 9600.00,  'Confirmed'),
(4, 6, 'Transport',     'Zoomcar Ertiga SUV Rental',      'ZMC-5521',     '2026-08-14 06:00:00', '2026-08-17 21:00:00', 7500.00,  'Confirmed');

-- 8. EXPENSES (Shared expenses paid by individual members)
INSERT INTO expenses (trip_id, paid_by, booking_id, title, category, amount, expense_date) VALUES
-- Trip 1 expenses
(1, 1, 1,    'Goa & Gokarna Stays (4 pax)',      'Accommodation', 16000.00, '2026-10-10'),
(1, 2, 2,    'Bus & Scooter Rentals',            'Transport',     10400.00, '2026-10-10'),
(1, 3, NULL, 'Curlies & Thalassa Group Dinners', 'Food',           8400.00, '2026-10-12'),
(1, 4, NULL, 'Parasailing & Water Sports',       'Activities',     4800.00, '2026-10-11'),
-- Trip 2 expenses
(2, 2, 3,    'Manali & Kasol Hostels (4 pax)',   'Accommodation', 18000.00, '2026-12-05'),
(2, 1, 4,    'Volvo Tickets Roundtrip',          'Transport',     11200.00, '2026-12-04'),
(2, 5, NULL, 'Solang Skiing & Gear Rent',        'Activities',     6400.00, '2026-12-06'),
(2, 6, NULL, 'Old Manali Cafe & Bonfire',        'Food',           4400.00, '2026-12-06'),
-- Trip 4 expenses
(4, 1, 6,    'Coorg Coffee Homestay (3 pax)',    'Accommodation',  9600.00, '2026-08-14'),
(4, 6, 7,    'SUV Rental + Fuel',                'Transport',      9000.00, '2026-08-14');

-- 9. EXPENSE_SPLITS (Individual shares, who owes whom, settled & pending)
INSERT INTO expense_splits (expense_id, user_id, owed_amount, paid_amount, settlement_status, settled_at) VALUES
-- Expense 1: 16000 / 4 = 4000 each (Paid by Nitish=1)
(1, 1, 4000.00, 4000.00, 'Settled', '2026-10-10 00:00:00'),
(1, 2, 4000.00, 4000.00, 'Settled', '2026-10-16 14:00:00'),
(1, 3, 4000.00, 4000.00, 'Settled', '2026-10-16 18:20:00'),
(1, 4, 4000.00, 4000.00, 'Settled', '2026-10-17 09:00:00'),

-- Expense 2: 10400 / 4 = 2600 each (Paid by Aarav=2)
(2, 1, 2600.00, 2600.00, 'Settled', '2026-10-16 14:10:00'),
(2, 2, 2600.00, 2600.00, 'Settled', '2026-10-10 00:00:00'),
(2, 3, 2600.00, 2600.00, 'Settled', '2026-10-17 11:00:00'),
(2, 4, 2600.00, 2600.00, 'Settled', '2026-10-17 12:30:00'),

-- Expense 3: 8400 / 4 = 2100 each (Paid by Diya=3)
(3, 1, 2100.00, 2100.00, 'Settled', '2026-10-16 18:25:00'),
(3, 2, 2100.00, 2100.00, 'Settled', '2026-10-17 15:00:00'),
(3, 3, 2100.00, 2100.00, 'Settled', '2026-10-12 00:00:00'),
(3, 4, 2100.00, 1000.00, 'Partial', NULL),

-- Expense 4: 4800 / 4 = 1200 each (Paid by Rohan=4)
(4, 1, 1200.00, 1200.00, 'Settled', '2026-10-17 09:05:00'),
(4, 2, 1200.00, 1200.00, 'Settled', '2026-10-17 16:00:00'),
(4, 3, 1200.00, 1200.00, 'Settled', '2026-10-18 10:00:00'),
(4, 4, 1200.00, 1200.00, 'Settled', '2026-10-11 00:00:00'),

-- Expense 5: 18000 / 4 = 4500 each (Paid by Aarav=2, Trip 2 ongoing)
(5, 2, 4500.00, 4500.00, 'Settled', '2026-12-05 00:00:00'),
(5, 1, 4500.00,    0.00, 'Pending', NULL),
(5, 5, 4500.00, 2000.00, 'Partial', NULL),
(5, 6, 4500.00,    0.00, 'Pending', NULL),

-- Expense 6: 11200 / 4 = 2800 each (Paid by Nitish=1, Trip 2 ongoing)
(6, 1, 2800.00, 2800.00, 'Settled', '2026-12-04 00:00:00'),
(6, 2, 2800.00,    0.00, 'Pending', NULL),
(6, 5, 2800.00,    0.00, 'Pending', NULL),
(6, 6, 2800.00,    0.00, 'Pending', NULL),

-- Expense 7: 6400 / 4 = 1600 each (Paid by Sneha=5)
(7, 5, 1600.00, 1600.00, 'Settled', '2026-12-06 00:00:00'),
(7, 1, 1600.00,    0.00, 'Pending', NULL),
(7, 2, 1600.00,    0.00, 'Pending', NULL),
(7, 6, 1600.00,    0.00, 'Pending', NULL),

-- Expense 8: 4400 / 4 = 1100 each (Paid by Kabir=6)
(8, 6, 1100.00, 1100.00, 'Settled', '2026-12-06 00:00:00'),
(8, 1, 1100.00,    0.00, 'Pending', NULL),
(8, 2, 1100.00,    0.00, 'Pending', NULL),
(8, 5, 1100.00,    0.00, 'Pending', NULL),

-- Expense 9: 9600 / 3 = 3200 each (Paid by Nitish=1, Trip 4)
(9, 1, 3200.00, 3200.00, 'Settled', '2026-08-14 00:00:00'),
(9, 3, 3200.00, 3200.00, 'Settled', '2026-08-18 12:00:00'),
(9, 6, 3200.00, 3200.00, 'Settled', '2026-08-18 15:00:00'),

-- Expense 10: 9000 / 3 = 3000 each (Paid by Kabir=6, Trip 4)
(10, 6, 3000.00, 3000.00, 'Settled', '2026-08-14 00:00:00'),
(10, 1, 3000.00, 3000.00, 'Settled', '2026-08-18 12:05:00'),
(10, 3, 3000.00, 3000.00, 'Settled', '2026-08-18 16:00:00');
