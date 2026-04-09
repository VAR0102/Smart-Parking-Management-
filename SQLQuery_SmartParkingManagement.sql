/* SMART PARKING MANAGEMENT SYSTEM*/


/* PART 1 — RESET DATABASE*/

USE master;
GO

IF DB_ID('smartparking_management') IS NOT NULL
BEGIN
    ALTER DATABASE smartparking_management SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE smartparking_management;
END
GO

CREATE DATABASE smartparking_management;
GO

USE smartparking_management;
GO


/* PART 2 — DDL: CREATE TABLES*/

CREATE TABLE Users (
    user_id INT PRIMARY KEY IDENTITY(1,1),
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(20) NOT NULL,
    CHECK (role IN ('driver', 'admin'))
);
GO

CREATE TABLE ParkingLot (
    lot_id INT PRIMARY KEY IDENTITY(1,1),
    lot_name VARCHAR(100) NOT NULL,
    address VARCHAR(150) NOT NULL,
    total_spaces INT NOT NULL,
    CHECK (total_spaces > 0)
);
GO

CREATE TABLE Vehicle (
    vehicle_id INT PRIMARY KEY IDENTITY(1,1),
    plate_number VARCHAR(20) NOT NULL UNIQUE,
    model VARCHAR(50) NOT NULL,
    color VARCHAR(30) NOT NULL,
    user_id INT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);
GO

CREATE TABLE ParkingSlot (
    slot_id INT PRIMARY KEY IDENTITY(1,1),
    slot_number VARCHAR(10) NOT NULL,
    floor_level INT NOT NULL,
    slot_type VARCHAR(20) NOT NULL,
    status VARCHAR(20) NOT NULL,
    lot_id INT NOT NULL,
    FOREIGN KEY (lot_id) REFERENCES ParkingLot(lot_id),
    UNIQUE (lot_id, slot_number),
    CHECK (slot_type IN ('standard', 'disabled', 'electric', 'vip')),
    CHECK (status IN ('available', 'reserved', 'occupied', 'out_of_service'))
);
GO

CREATE TABLE Reservation (
    reservation_id INT PRIMARY KEY IDENTITY(1,1),
    reservation_date DATE NOT NULL,
    start_time DATETIME NOT NULL,
    end_time DATETIME NOT NULL,
    status VARCHAR(20) NOT NULL,
    user_id INT NOT NULL,
    vehicle_id INT NOT NULL,
    slot_id INT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES Users(user_id),
    FOREIGN KEY (vehicle_id) REFERENCES Vehicle(vehicle_id),
    FOREIGN KEY (slot_id) REFERENCES ParkingSlot(slot_id),
    CHECK (end_time > start_time),
    CHECK (status IN ('pending', 'confirmed', 'cancelled', 'completed'))
);
GO

CREATE TABLE Payment (
    payment_id INT PRIMARY KEY IDENTITY(1,1),
    amount DECIMAL(10,2) NOT NULL,
    payment_date DATETIME NOT NULL,
    payment_method VARCHAR(30) NOT NULL,
    payment_status VARCHAR(20) NOT NULL,
    reservation_id INT NOT NULL UNIQUE,
    FOREIGN KEY (reservation_id) REFERENCES Reservation(reservation_id),
    CHECK (amount >= 0),
    CHECK (payment_method IN ('cash', 'card', 'online')),
    CHECK (payment_status IN ('paid', 'pending', 'failed'))
);
GO

CREATE TABLE ParkingSession (
    session_id INT PRIMARY KEY IDENTITY(1,1),
    entry_time DATETIME NOT NULL,
    exit_time DATETIME NULL,
    duration INT NULL,
    total_fee DECIMAL(10,2) DEFAULT 0,
    vehicle_id INT NOT NULL,
    slot_id INT NOT NULL,
    FOREIGN KEY (vehicle_id) REFERENCES Vehicle(vehicle_id),
    FOREIGN KEY (slot_id) REFERENCES ParkingSlot(slot_id),
    CHECK (total_fee >= 0),
    CHECK (exit_time IS NULL OR exit_time > entry_time)
);
GO


/* PART 3 — DML: INSERT DATA*/


/*  Users: 45 records */
DECLARE @i INT = 1;

WHILE @i <= 45
BEGIN
    INSERT INTO Users (full_name, email, phone, password_hash, role)
    VALUES (
        'User ' + CAST(@i AS VARCHAR(10)),
        'user' + CAST(@i AS VARCHAR(10)) + '@mail.com',
        '099000' + RIGHT('000' + CAST(@i AS VARCHAR(10)), 3),
        'hashed_pass_' + CAST(@i AS VARCHAR(10)),
        CASE WHEN @i <= 3 THEN 'admin' ELSE 'driver' END
    );

    SET @i = @i + 1;
END;
GO


/* ParkingLot: 40 records */
DECLARE @i INT = 1;

WHILE @i <= 40
BEGIN
    INSERT INTO ParkingLot (lot_name, address, total_spaces)
    VALUES (
        'Parking Lot ' + CAST(@i AS VARCHAR(10)),
        'District ' + CAST(@i AS VARCHAR(10)) + ', Yerevan',
        50 + @i
    );

    SET @i = @i + 1;
END;
GO


/*  Vehicle: 45 records */
DECLARE @i INT = 1;

WHILE @i <= 45
BEGIN
    INSERT INTO Vehicle (plate_number, model, color, user_id)
    VALUES (
        'AA' + RIGHT('000' + CAST(@i AS VARCHAR(10)), 3) + 'AM',
        CASE (@i % 5)
            WHEN 0 THEN 'Toyota'
            WHEN 1 THEN 'BMW'
            WHEN 2 THEN 'Mercedes'
            WHEN 3 THEN 'Kia'
            ELSE 'Hyundai'
        END,
        CASE (@i % 4)
            WHEN 0 THEN 'Black'
            WHEN 1 THEN 'White'
            WHEN 2 THEN 'Silver'
            ELSE 'Blue'
        END,
        @i
    );

    SET @i = @i + 1;
END;
GO


/* ---------- ParkingSlot: 120 records ---------- */
/* 3 slots per lot * 40 lots = 120 slots */
DECLARE @lot_id INT = 1;
DECLARE @slot_num INT;

WHILE @lot_id <= 40
BEGIN
    SET @slot_num = 1;

    WHILE @slot_num <= 3
    BEGIN
        INSERT INTO ParkingSlot (slot_number, floor_level, slot_type, status, lot_id)
        VALUES (
            'S' + CAST(@slot_num AS VARCHAR(10)),
            CASE WHEN @slot_num = 3 THEN 2 ELSE 1 END,
            CASE @slot_num
                WHEN 1 THEN 'standard'
                WHEN 2 THEN 'electric'
                ELSE 'vip'
            END,
            'available',
            @lot_id
        );

        SET @slot_num = @slot_num + 1;
    END;

    SET @lot_id = @lot_id + 1;
END;
GO


/* Reservation: 50 records */
DECLARE @i INT = 1;
DECLARE @base DATETIME = '2026-03-01 08:00:00';

WHILE @i <= 50
BEGIN
    INSERT INTO Reservation (
        reservation_date,
        start_time,
        end_time,
        status,
        user_id,
        vehicle_id,
        slot_id
    )
    VALUES (
        CAST(DATEADD(DAY, @i, @base) AS DATE),
        DATEADD(DAY, @i, @base),
        DATEADD(HOUR, 2, DATEADD(DAY, @i, @base)),
        CASE
            WHEN @i % 4 = 0 THEN 'cancelled'
            WHEN @i % 5 = 0 THEN 'completed'
            ELSE 'confirmed'
        END,
        ((@i - 1) % 45) + 1,
        ((@i - 1) % 45) + 1,
        ((@i - 1) % 120) + 1
    );

    SET @i = @i + 1;
END;
GO


/* Payment: 50 records */

DECLARE @i INT = 1;
DECLARE @payDate DATETIME = '2026-03-01 10:00:00';

WHILE @i <= 50
BEGIN
    INSERT INTO Payment (
        amount,
        payment_date,
        payment_method,
        payment_status,
        reservation_id
    )
    VALUES (
        1000 + (@i * 50),
        DATEADD(DAY, @i, @payDate),
        CASE (@i % 3)
            WHEN 0 THEN 'cash'
            WHEN 1 THEN 'card'
            ELSE 'online'
        END,
        CASE
            WHEN @i % 6 = 0 THEN 'failed'
            WHEN @i % 4 = 0 THEN 'pending'
            ELSE 'paid'
        END,
        @i
    );

    SET @i = @i + 1;
END;
GO


/*  ParkingSession: 50 records */
DECLARE @i INT = 1;
DECLARE @entry DATETIME = '2026-03-01 09:00:00';

WHILE @i <= 50
BEGIN
    INSERT INTO ParkingSession (
        entry_time,
        exit_time,
        duration,
        total_fee,
        vehicle_id,
        slot_id
    )
    VALUES (
        DATEADD(DAY, @i, @entry),
        DATEADD(HOUR, 3 + (@i % 3), DATEADD(DAY, @i, @entry)),
        180 + ((@i % 3) * 60),
        1500 + (@i * 20),
        ((@i - 1) % 45) + 1,
        ((@i - 1) % 120) + 1
    );

    SET @i = @i + 1;
END;
GO


/* PART 4 — CHECK COUNTS*/

SELECT 'Users' AS table_name, COUNT(*) AS total_rows FROM Users
UNION ALL
SELECT 'ParkingLot', COUNT(*) FROM ParkingLot
UNION ALL
SELECT 'Vehicle', COUNT(*) FROM Vehicle
UNION ALL
SELECT 'ParkingSlot', COUNT(*) FROM ParkingSlot
UNION ALL
SELECT 'Reservation', COUNT(*) FROM Reservation
UNION ALL
SELECT 'Payment', COUNT(*) FROM Payment
UNION ALL
SELECT 'ParkingSession', COUNT(*) FROM ParkingSession;
GO


/* PART 5 — DQL QUERIES*/

-- 1. All available slots
SELECT *
FROM ParkingSlot
WHERE status = 'available';
GO

-- 2. Reservation details with user names
SELECT r.reservation_id, u.full_name, r.start_time, r.end_time, r.status
FROM Reservation r
JOIN Users u ON r.user_id = u.user_id;
GO

-- 3. Payment details
SELECT p.payment_id, p.amount, p.payment_method, p.payment_status, r.reservation_id
FROM Payment p
JOIN Reservation r ON p.reservation_id = r.reservation_id;
GO

-- 4. Total slots per parking lot
SELECT pl.lot_name, COUNT(ps.slot_id) AS total_slots
FROM ParkingLot pl
LEFT JOIN ParkingSlot ps ON pl.lot_id = ps.lot_id
GROUP BY pl.lot_name;
GO

-- 5. Confirmed reservations
SELECT *
FROM Reservation
WHERE status = 'confirmed';
GO

-- 6. Paid reservations with user names
SELECT r.reservation_id, u.full_name, p.amount, p.payment_status
FROM Reservation r
JOIN Users u ON r.user_id = u.user_id
JOIN Payment p ON r.reservation_id = p.reservation_id
WHERE p.payment_status = 'paid';
GO

-- 7. Average parking session duration
SELECT AVG(duration) AS avg_duration_minutes
FROM ParkingSession;
GO

-- 8. Top 10 most expensive payments
SELECT TOP 10 *
FROM Payment
ORDER BY amount DESC;
GO

-- 9. Vehicles owned by each user
SELECT u.full_name, v.plate_number, v.model
FROM Users u
JOIN Vehicle v ON u.user_id = v.user_id;
GO

-- 10. Reservations per parking lot
SELECT pl.lot_name, COUNT(r.reservation_id) AS reservation_count
FROM Reservation r
JOIN ParkingSlot ps ON r.slot_id = ps.slot_id
JOIN ParkingLot pl ON ps.lot_id = pl.lot_id
GROUP BY pl.lot_name
ORDER BY reservation_count DESC;
GO


/* PART 6 — VIEWS */

CREATE VIEW vw_available_slots AS
SELECT ps.slot_id, ps.slot_number, ps.slot_type, ps.status, pl.lot_name
FROM ParkingSlot ps
JOIN ParkingLot pl ON ps.lot_id = pl.lot_id
WHERE ps.status = 'available';
GO

CREATE VIEW vw_reservation_details AS
SELECT
    r.reservation_id,
    u.full_name,
    v.plate_number,
    ps.slot_number,
    r.start_time,
    r.end_time,
    r.status
FROM Reservation r
JOIN Users u ON r.user_id = u.user_id
JOIN Vehicle v ON r.vehicle_id = v.vehicle_id
JOIN ParkingSlot ps ON r.slot_id = ps.slot_id;
GO

CREATE VIEW vw_payment_summary AS
SELECT
    p.payment_id,
    p.amount,
    p.payment_method,
    p.payment_status,
    r.reservation_id,
    u.full_name
FROM Payment p
JOIN Reservation r ON p.reservation_id = r.reservation_id
JOIN Users u ON r.user_id = u.user_id;
GO

CREATE VIEW vw_active_sessions AS
SELECT
    session_id,
    vehicle_id,
    slot_id,
    entry_time,
    exit_time,
    duration,
    total_fee
FROM ParkingSession
WHERE exit_time IS NOT NULL;
GO


/* PART 7 — INDEXES */

CREATE INDEX idx_vehicle_plate_number
ON Vehicle(plate_number);
GO

CREATE INDEX idx_parkingslot_status
ON ParkingSlot(status);
GO

CREATE INDEX idx_reservation_start_time
ON Reservation(start_time);
GO

CREATE INDEX idx_payment_status
ON Payment(payment_status);
GO


/* PART 8 — TRIGGERS */

CREATE TRIGGER trg_reservation_insert_update_slot
ON Reservation
AFTER INSERT
AS
BEGIN
    UPDATE ps
    SET ps.status = 'reserved'
    FROM ParkingSlot ps
    JOIN inserted i ON ps.slot_id = i.slot_id;
END;
GO

CREATE TRIGGER trg_reservation_status_release_slot
ON Reservation
AFTER UPDATE
AS
BEGIN
    UPDATE ps
    SET ps.status = 'available'
    FROM ParkingSlot ps
    JOIN inserted i ON ps.slot_id = i.slot_id
    WHERE i.status IN ('cancelled', 'completed');
END;
GO

CREATE TRIGGER trg_payment_paid_confirm_reservation
ON Payment
AFTER INSERT
AS
BEGIN
    UPDATE r
    SET r.status = 'confirmed'
    FROM Reservation r
    JOIN inserted i ON r.reservation_id = i.reservation_id
    WHERE i.payment_status = 'paid';
END;
GO


/* PART 9 — SYNC SLOT STATUS FOR EXISTING DATA */

UPDATE ParkingSlot
SET status = 'available';
GO

UPDATE ps
SET ps.status = 'reserved'
FROM ParkingSlot ps
JOIN Reservation r ON ps.slot_id = r.slot_id
WHERE r.status IN ('pending', 'confirmed');
GO


/* =====================================================
   PART 10 — STORED PROCEDURES
   ===================================================== */

CREATE PROCEDURE sp_create_reservation
    @user_id INT,
    @vehicle_id INT,
    @slot_id INT,
    @start_time DATETIME,
    @end_time DATETIME
AS
BEGIN
    INSERT INTO Reservation (
        reservation_date,
        start_time,
        end_time,
        status,
        user_id,
        vehicle_id,
        slot_id
    )
    VALUES (
        CAST(GETDATE() AS DATE),
        @start_time,
        @end_time,
        'pending',
        @user_id,
        @vehicle_id,
        @slot_id
    );
END;
GO

CREATE PROCEDURE sp_cancel_reservation
    @reservation_id INT
AS
BEGIN
    UPDATE Reservation
    SET status = 'cancelled'
    WHERE reservation_id = @reservation_id;
END;
GO

CREATE PROCEDURE sp_total_paid_revenue
AS
BEGIN
    SELECT SUM(amount) AS total_paid_revenue
    FROM Payment
    WHERE payment_status = 'paid';
END;
GO

CREATE PROCEDURE sp_user_reservations
    @user_id INT
AS
BEGIN
    SELECT *
    FROM Reservation
    WHERE user_id = @user_id;
END;
GO


/* PART 11 — DCL */

CREATE ROLE parking_admin;
GO

CREATE ROLE parking_staff;
GO

GRANT SELECT, INSERT, UPDATE, DELETE ON Users TO parking_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON Vehicle TO parking_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON ParkingLot TO parking_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON ParkingSlot TO parking_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON Reservation TO parking_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON Payment TO parking_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON ParkingSession TO parking_admin;
GO

GRANT SELECT ON ParkingLot TO parking_staff;
GRANT SELECT ON ParkingSlot TO parking_staff;
GRANT SELECT, INSERT ON Reservation TO parking_staff;
GRANT SELECT ON Payment TO parking_staff;
GO

REVOKE INSERT ON Payment FROM parking_staff;
GO
CREATE USER admin_demo WITHOUT LOGIN;
CREATE USER staff_demo WITHOUT LOGIN;
GO

ALTER ROLE parking_admin ADD MEMBER admin_demo;
ALTER ROLE parking_staff ADD MEMBER staff_demo;
GO


/* PART 12 — TEST QUERIES */

SELECT * FROM vw_available_slots;
GO

SELECT * FROM vw_reservation_details;
GO

SELECT * FROM vw_payment_summary;
GO

SELECT * FROM vw_active_sessions;
GO

EXEC sp_total_paid_revenue;
GO

EXEC sp_user_reservations @user_id = 5;
GO