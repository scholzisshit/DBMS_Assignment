-- ============================================================================
-- Tripster – Friends' Trip Planner and Management System
-- File: 01_schema.sql
-- Purpose: 3NF Relational Database Schema (9 Tables) for MySQL 8+ / 9+
-- ============================================================================

DROP DATABASE IF EXISTS tripster_db;
CREATE DATABASE tripster_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE tripster_db;

-- 1. USERS: Stores registered friends/users and their payment profile
CREATE TABLE users (
    user_id     INT AUTO_INCREMENT PRIMARY KEY,
    full_name   VARCHAR(100) NOT NULL,
    email       VARCHAR(120) NOT NULL UNIQUE,
    phone       VARCHAR(20)  NOT NULL,
    upi_id      VARCHAR(80)  NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. TRIPS: Core trip metadata created by an organizer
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
    CONSTRAINT fk_trips_creator FOREIGN KEY (created_by)
        REFERENCES users(user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_trip_dates  CHECK (end_date >= start_date),
    CONSTRAINT chk_trip_budget CHECK (estimated_budget >= 0)
);

-- 3. DESTINATIONS: Master catalog of travel destinations
CREATE TABLE destinations (
    destination_id   INT AUTO_INCREMENT PRIMARY KEY,
    city             VARCHAR(80) NOT NULL,
    state_or_country VARCHAR(80) NOT NULL,
    category         ENUM('Beach', 'Hill Station', 'Heritage', 'Adventure', 'City', 'Wildlife') NOT NULL,
    CONSTRAINT uq_destination UNIQUE (city, state_or_country)
);

-- 4. TRIP_DESTINATIONS: M:N junction resolving multiple destinations per trip
CREATE TABLE trip_destinations (
    trip_dest_id   INT AUTO_INCREMENT PRIMARY KEY,
    trip_id        INT  NOT NULL,
    destination_id INT  NOT NULL,
    arrival_date   DATE NOT NULL,
    departure_date DATE NOT NULL,
    visit_order    INT  NOT NULL DEFAULT 1,
    notes          VARCHAR(255) NULL,
    CONSTRAINT fk_td_trip FOREIGN KEY (trip_id)
        REFERENCES trips(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_td_dest FOREIGN KEY (destination_id)
        REFERENCES destinations(destination_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT uq_trip_dest_order UNIQUE (trip_id, destination_id, visit_order),
    CONSTRAINT chk_td_dates CHECK (departure_date >= arrival_date)
);

-- 5. TRIP_MEMBERS: M:N junction for user participation, invitations & trip reviews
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
    CONSTRAINT fk_tm_trip FOREIGN KEY (trip_id)
        REFERENCES trips(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_tm_user FOREIGN KEY (user_id)
        REFERENCES users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT uq_trip_member UNIQUE (trip_id, user_id),
    CONSTRAINT chk_review_rating CHECK (review_rating IS NULL OR (review_rating BETWEEN 1 AND 5))
);

-- 6. ITINERARY_ACTIVITIES: Day-by-day planned activities per trip & destination
CREATE TABLE itinerary_activities (
    activity_id    INT AUTO_INCREMENT PRIMARY KEY,
    trip_id        INT NOT NULL,
    destination_id INT NOT NULL,
    activity_title VARCHAR(140) NOT NULL,
    activity_date  DATE NOT NULL,
    start_time     TIME NULL,
    estimated_cost DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    status         ENUM('Planned', 'Done', 'Skipped') NOT NULL DEFAULT 'Planned',
    CONSTRAINT fk_act_trip FOREIGN KEY (trip_id)
        REFERENCES trips(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_act_dest FOREIGN KEY (destination_id)
        REFERENCES destinations(destination_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_act_cost CHECK (estimated_cost >= 0)
);

-- 7. BOOKINGS: Hotel/accommodation and transportation bookings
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
    CONSTRAINT fk_book_trip FOREIGN KEY (trip_id)
        REFERENCES trips(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_book_user FOREIGN KEY (booked_by)
        REFERENCES users(user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_book_dates CHECK (check_out_or_arrive >= check_in_or_depart),
    CONSTRAINT chk_book_cost  CHECK (total_cost >= 0)
);

-- 8. EXPENSES: Shared expenses paid by a member during a trip
CREATE TABLE expenses (
    expense_id   INT AUTO_INCREMENT PRIMARY KEY,
    trip_id      INT NOT NULL,
    paid_by      INT NOT NULL,
    booking_id   INT NULL,
    title        VARCHAR(140) NOT NULL,
    category     ENUM('Accommodation', 'Transport', 'Food', 'Activities', 'Misc') NOT NULL,
    amount       DECIMAL(10,2) NOT NULL,
    expense_date DATE NOT NULL,
    CONSTRAINT fk_exp_trip FOREIGN KEY (trip_id)
        REFERENCES trips(trip_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_exp_payer FOREIGN KEY (paid_by)
        REFERENCES users(user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_exp_booking FOREIGN KEY (booking_id)
        REFERENCES bookings(booking_id) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_exp_amount CHECK (amount > 0)
);

-- 9. EXPENSE_SPLITS: Tracks each member's owed share and settlement status
CREATE TABLE expense_splits (
    split_id          INT AUTO_INCREMENT PRIMARY KEY,
    expense_id        INT NOT NULL,
    user_id           INT NOT NULL,
    owed_amount       DECIMAL(10,2) NOT NULL,
    paid_amount       DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    settlement_status ENUM('Pending', 'Partial', 'Settled') NOT NULL DEFAULT 'Pending',
    settled_at        DATETIME NULL,
    CONSTRAINT fk_split_expense FOREIGN KEY (expense_id)
        REFERENCES expenses(expense_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_split_user FOREIGN KEY (user_id)
        REFERENCES users(user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT uq_expense_user UNIQUE (expense_id, user_id),
    CONSTRAINT chk_split_amounts CHECK (owed_amount >= 0 AND paid_amount >= 0 AND paid_amount <= owed_amount)
);
