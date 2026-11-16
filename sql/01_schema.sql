-- =====================================================================
-- CONTACT MANAGEMENT DATABASE SYSTEM
-- Database Schema Definition (DDL)
-- Compatible with SQLite, MySQL, and PostgreSQL (ANSI SQL standard)
-- =====================================================================

-- Enable Foreign Key constraints (required for SQLite)
PRAGMA foreign_keys = ON;

-- Drop views if they exist
DROP VIEW IF EXISTS v_contact_full_details;
DROP VIEW IF EXISTS v_contact_summary;

-- Drop junction and child tables first (referential integrity)
DROP TABLE IF EXISTS contact_group_members;
DROP TABLE IF EXISTS addresses;
DROP TABLE IF EXISTS email_addresses;
DROP TABLE IF EXISTS phone_numbers;
DROP TABLE IF EXISTS groups;
DROP TABLE IF EXISTS contacts;
DROP TABLE IF EXISTS users;

-- =====================================================================
-- 1. USERS TABLE
-- Represents the owners/accounts managing their address books.
-- =====================================================================
CREATE TABLE users (
    user_id INTEGER PRIMARY KEY AUTOINCREMENT,
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================================
-- 2. CONTACTS TABLE
-- Core contact records belonging to an application user.
-- =====================================================================
CREATE TABLE contacts (
    contact_id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50),
    company VARCHAR(100),
    job_title VARCHAR(100),
    notes TEXT,
    is_starred BOOLEAN DEFAULT 0 CHECK (is_starred IN (0, 1)),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_contacts_user
        FOREIGN KEY (user_id) 
        REFERENCES users (user_id) 
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- =====================================================================
-- 3. PHONE NUMBERS TABLE (1-to-Many with Contacts)
-- Supports multiple categorized phone numbers per contact.
-- =====================================================================
CREATE TABLE phone_numbers (
    phone_id INTEGER PRIMARY KEY AUTOINCREMENT,
    contact_id INTEGER NOT NULL,
    phone_type VARCHAR(20) NOT NULL CHECK (phone_type IN ('Mobile', 'Home', 'Work', 'Main', 'Other')),
    phone_number VARCHAR(30) NOT NULL,
    is_primary BOOLEAN DEFAULT 0 CHECK (is_primary IN (0, 1)),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_phones_contact
        FOREIGN KEY (contact_id) 
        REFERENCES contacts (contact_id) 
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- =====================================================================
-- 4. EMAIL ADDRESSES TABLE (1-to-Many with Contacts)
-- Supports multiple categorized email addresses per contact.
-- =====================================================================
CREATE TABLE email_addresses (
    email_id INTEGER PRIMARY KEY AUTOINCREMENT,
    contact_id INTEGER NOT NULL,
    email_type VARCHAR(20) NOT NULL CHECK (email_type IN ('Personal', 'Work', 'Other')),
    email_address VARCHAR(100) NOT NULL,
    is_primary BOOLEAN DEFAULT 0 CHECK (is_primary IN (0, 1)),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_emails_contact
        FOREIGN KEY (contact_id) 
        REFERENCES contacts (contact_id) 
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- =====================================================================
-- 5. PHYSICAL ADDRESSES TABLE (1-to-Many with Contacts)
-- Supports physical/mailing addresses for contacts.
-- =====================================================================
CREATE TABLE addresses (
    address_id INTEGER PRIMARY KEY AUTOINCREMENT,
    contact_id INTEGER NOT NULL,
    address_type VARCHAR(20) NOT NULL CHECK (address_type IN ('Home', 'Work', 'Other')),
    street VARCHAR(255) NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(100) DEFAULT 'USA',
    is_primary BOOLEAN DEFAULT 0 CHECK (is_primary IN (0, 1)),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_addresses_contact
        FOREIGN KEY (contact_id) 
        REFERENCES contacts (contact_id) 
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- =====================================================================
-- 6. GROUPS TABLE
-- Categorization groups (e.g., Family, Friends, Coworkers, VIP Clients)
-- Each user manages their own set of groups.
-- =====================================================================
CREATE TABLE groups (
    group_id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL,
    group_name VARCHAR(50) NOT NULL,
    description VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_groups_user
        FOREIGN KEY (user_id) 
        REFERENCES users (user_id) 
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT uq_user_group
        UNIQUE (user_id, group_name)
);

-- =====================================================================
-- 7. CONTACT_GROUP_MEMBERS (Junction Table: Many-to-Many)
-- Connects contacts to groups (a contact can be in multiple groups, 
-- and a group contains multiple contacts).
-- =====================================================================
CREATE TABLE contact_group_members (
    contact_id INTEGER NOT NULL,
    group_id INTEGER NOT NULL,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (contact_id, group_id),
    CONSTRAINT fk_cgm_contact
        FOREIGN KEY (contact_id) 
        REFERENCES contacts (contact_id) 
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_cgm_group
        FOREIGN KEY (group_id) 
        REFERENCES groups (group_id) 
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- =====================================================================
-- INDEXES FOR PERFORMANCE OPTIMIZATION
-- Speeds up frequent searches, joins, and filters.
-- =====================================================================
CREATE INDEX idx_contacts_user_id ON contacts (user_id);
CREATE INDEX idx_contacts_names ON contacts (last_name, first_name);
CREATE INDEX idx_phone_contact_id ON phone_numbers (contact_id);
CREATE INDEX idx_phone_number ON phone_numbers (phone_number);
CREATE INDEX idx_email_contact_id ON email_addresses (contact_id);
CREATE INDEX idx_email_address ON email_addresses (email_address);
CREATE INDEX idx_groups_user_id ON groups (user_id);
CREATE INDEX idx_cgm_group_id ON contact_group_members (group_id);

-- =====================================================================
-- HELPFUL DATABASE VIEWS
-- =====================================================================

-- View 1: Contact summary with primary phone and email
CREATE VIEW v_contact_summary AS
SELECT 
    c.contact_id,
    c.user_id,
    c.first_name,
    c.last_name,
    TRIM(c.first_name || ' ' || COALESCE(c.last_name, '')) AS full_name,
    c.company,
    c.job_title,
    c.is_starred,
    p.phone_number AS primary_phone,
    p.phone_type AS primary_phone_type,
    e.email_address AS primary_email,
    e.email_type AS primary_email_type
FROM contacts c
LEFT JOIN phone_numbers p ON c.contact_id = p.contact_id AND p.is_primary = 1
LEFT JOIN email_addresses e ON c.contact_id = e.contact_id AND e.is_primary = 1;

-- View 2: Complete contact profile with aggregated phones, emails & groups
CREATE VIEW v_contact_full_details AS
SELECT 
    c.contact_id,
    c.user_id,
    TRIM(c.first_name || ' ' || COALESCE(c.last_name, '')) AS full_name,
    c.company,
    c.job_title,
    c.is_starred,
    c.notes,
    COALESCE(
        (SELECT GROUP_CONCAT(phone_type || ': ' || phone_number, ', ') 
         FROM phone_numbers 
         WHERE contact_id = c.contact_id), 
        'None'
    ) AS all_phones,
    COALESCE(
        (SELECT GROUP_CONCAT(email_type || ': ' || email_address, ', ') 
         FROM email_addresses 
         WHERE contact_id = c.contact_id), 
        'None'
    ) AS all_emails,
    COALESCE(
        (SELECT GROUP_CONCAT(g.group_name, ', ') 
         FROM groups g 
         INNER JOIN contact_group_members cgm ON g.group_id = cgm.group_id 
         WHERE cgm.contact_id = c.contact_id), 
        'Unassigned'
    ) AS assigned_groups
FROM contacts c;
