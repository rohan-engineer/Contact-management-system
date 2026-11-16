-- =====================================================================
-- CONTACT MANAGEMENT DATABASE SYSTEM
-- Seed Data Script
-- Populates the database with realistic sample records.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Insert Sample Users
-- ---------------------------------------------------------------------
INSERT INTO users (user_id, username, email, password_hash, first_name, last_name) VALUES
(1, 'alex_miller', 'alex.miller@example.com', 'scrypt$hash$e89b21f', 'Alex', 'Miller'),
(2, 'sarah_connor', 'sarah.c@techcorp.io', 'scrypt$hash$f44a99c', 'Sarah', 'Connor');

-- ---------------------------------------------------------------------
-- 2. Insert Contact Groups (User 1 & User 2)
-- ---------------------------------------------------------------------
INSERT INTO groups (group_id, user_id, group_name, description) VALUES
(1, 1, 'Family', 'Close relatives and family members'),
(2, 1, 'Tech Colleagues', 'Software engineers, architects, and co-workers'),
(3, 1, 'VIP Clients', 'High-priority enterprise consulting clients'),
(4, 1, 'Gym Buddies', 'Fitness and workout circle'),
(5, 2, 'Leadership Team', 'Department heads and executive stakeholders'),
(6, 2, 'Vendors', 'Hardware, cloud, and logistics suppliers');

-- ---------------------------------------------------------------------
-- 3. Insert Contacts for User 1 (Alex Miller)
-- ---------------------------------------------------------------------
INSERT INTO contacts (contact_id, user_id, first_name, last_name, company, job_title, notes, is_starred) VALUES
(1, 1, 'Elena', 'Rostova', 'Starlight Quantum Inc.', 'Lead AI Researcher', 'Key contact for Q3 joint research initiative. Prefers email.', 1),
(2, 1, 'Marcus', 'Chen', 'Apex Cloud Systems', 'DevOps Director', 'Met at Cloud Native Summit 2025. Expert in Kubernetes.', 1),
(3, 1, 'David', 'Miller', 'Miller Architecture Group', 'Principal Architect', 'Alex''s older brother. Birthday on October 14th.', 0),
(4, 1, 'Emily', 'Watson', 'FinTech Frontiers', 'VP of Product', 'Interested in our enterprise analytics suite.', 1),
(5, 1, 'Raj', 'Patel', 'Starlight Quantum Inc.', 'Senior Backend Engineer', 'Collaborator on distributed database synchronization.', 0),
(6, 1, 'Jessica', 'Taylor', 'CrossFit Apex', 'Head Trainer', 'Personal trainer at downtown fitness center.', 0),
(7, 1, 'Robert', 'Langdon', 'Harvard University', 'Symbology Professor', 'Occasional consulting advisor on cryptographic protocols.', 0),
(8, 1, 'Aisha', 'Al-Mansoor', 'Oasis Renewable Tech', 'Chief Sustainability Officer', 'Prospective angel investor in green compute.', 1);

-- Insert Contacts for User 2 (Sarah Connor)
INSERT INTO contacts (contact_id, user_id, first_name, last_name, company, job_title, notes, is_starred) VALUES
(9, 2, 'John', 'Vance', 'Cyberdyne Global', 'Head of Security', 'Coordinates quarterly external security penetration audits.', 1),
(10, 2, 'Lisa', 'Kudrow', 'CloudServe Infrastructure', 'Account Manager', 'Primary supplier for server racks and network switches.', 0);

-- ---------------------------------------------------------------------
-- 4. Insert Phone Numbers (Multiple types per contact)
-- ---------------------------------------------------------------------
INSERT INTO phone_numbers (contact_id, phone_type, phone_number, is_primary) VALUES
-- Elena Rostova (Contact 1): Mobile (primary) and Work
(1, 'Mobile', '+1-415-555-0192', 1),
(1, 'Work', '+1-415-555-0193', 0),

-- Marcus Chen (Contact 2): Mobile (primary) and Work
(2, 'Mobile', '+1-206-555-0144', 1),
(2, 'Work', '+1-206-555-0199', 0),

-- David Miller (Contact 3): Mobile (primary) and Home
(3, 'Mobile', '+1-312-555-0111', 1),
(3, 'Home', '+1-312-555-0112', 0),

-- Emily Watson (Contact 4): Work (primary) and Mobile
(4, 'Work', '+1-212-555-0820', 1),
(4, 'Mobile', '+1-917-555-0348', 0),

-- Raj Patel (Contact 5): Mobile
(5, 'Mobile', '+1-415-555-0777', 1),

-- Jessica Taylor (Contact 6): Mobile
(6, 'Mobile', '+1-415-555-0931', 1),

-- Robert Langdon (Contact 7): Work
(7, 'Work', '+1-617-555-0188', 1),

-- Aisha Al-Mansoor (Contact 8): Mobile & Main office
(8, 'Mobile', '+971-50-555-1234', 1),
(8, 'Main', '+971-4-555-5678', 0),

-- John Vance (Contact 9 - User 2)
(9, 'Mobile', '+1-512-555-0129', 1),

-- Lisa Kudrow (Contact 10 - User 2)
(10, 'Work', '+1-800-555-0170', 1);

-- ---------------------------------------------------------------------
-- 5. Insert Email Addresses (Multiple types per contact)
-- ---------------------------------------------------------------------
INSERT INTO email_addresses (contact_id, email_type, email_address, is_primary) VALUES
-- Elena Rostova
(1, 'Work', 'e.rostova@starlightquantum.com', 1),
(1, 'Personal', 'elena.rostova.academic@gmail.com', 0),

-- Marcus Chen
(2, 'Work', 'mchen@apexcloud.io', 1),
(2, 'Personal', 'marcus.chen.hikes@gmail.com', 0),

-- David Miller
(3, 'Personal', 'david@millerfamily.net', 1),
(3, 'Work', 'dmiller@millerarchitects.com', 0),

-- Emily Watson
(4, 'Work', 'ewatson@fintechfrontiers.com', 1),

-- Raj Patel
(5, 'Work', 'raj.patel@starlightquantum.com', 1),

-- Jessica Taylor
(6, 'Personal', 'jessica.crossfit@gmail.com', 1),

-- Robert Langdon
(7, 'Work', 'rlangdon@fas.harvard.edu', 1),

-- Aisha Al-Mansoor
(8, 'Work', 'aisha.mansoor@oasisrenewables.ae', 1),
(8, 'Personal', 'aisha.almansoor@post.harvard.edu', 0),

-- John Vance
(9, 'Work', 'jvance@cyberdyne.com', 1),

-- Lisa Kudrow
(10, 'Work', 'lisa.k@cloudserve.net', 1);

-- ---------------------------------------------------------------------
-- 6. Insert Physical Addresses
-- ---------------------------------------------------------------------
INSERT INTO addresses (contact_id, address_type, street, city, state, postal_code, country, is_primary) VALUES
(1, 'Work', '100 Quantum Way, Suite 400', 'San Francisco', 'CA', '94107', 'USA', 1),
(2, 'Work', '800 Cloud Vista Blvd', 'Seattle', 'WA', '98101', 'USA', 1),
(3, 'Home', '742 Evergreen Terrace', 'Chicago', 'IL', '60614', 'USA', 1),
(4, 'Work', '350 5th Avenue, 58th Floor', 'New York', 'NY', '10118', 'USA', 1),
(8, 'Work', 'Al Sila Tower, ADGM Square', 'Abu Dhabi', NULL, '00000', 'UAE', 1);

-- ---------------------------------------------------------------------
-- 7. Assign Contacts to Groups (Many-to-Many junction records)
-- ---------------------------------------------------------------------
INSERT INTO contact_group_members (contact_id, group_id) VALUES
-- Elena Rostova -> Tech Colleagues & VIP Clients
(1, 2),
(1, 3),

-- Marcus Chen -> Tech Colleagues
(2, 2),

-- David Miller -> Family
(3, 1),

-- Emily Watson -> VIP Clients
(4, 3),

-- Raj Patel -> Tech Colleagues
(5, 2),

-- Jessica Taylor -> Gym Buddies
(6, 4),

-- Aisha Al-Mansoor -> VIP Clients
(8, 3),

-- John Vance (User 2) -> Leadership Team
(9, 5),

-- Lisa Kudrow (User 2) -> Vendors
(10, 6);
-- Note: Robert Langdon (Contact 7) is intentionally not added to any group
-- to demonstrate the "unorganized / ungrouped contacts" query.
