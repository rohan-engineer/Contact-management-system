-- =====================================================================
-- CONTACT MANAGEMENT DATABASE SYSTEM
-- Developed SQL Queries for Information Retrieval and Organization
-- Demonstrates multi-table joins, subqueries, grouping, and aggregations.
-- =====================================================================

-- =====================================================================
-- QUERY 1: Standard Address Book for a User
-- Retrieves all contacts belonging to User 1 (Alex Miller) with their
-- primary phone number and primary email address.
-- =====================================================================
SELECT 
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS full_name,
    c.company,
    c.job_title,
    COALESCE(p.phone_number, 'N/A') AS primary_phone,
    COALESCE(p.phone_type, '-') AS phone_type,
    COALESCE(e.email_address, 'N/A') AS primary_email,
    COALESCE(e.email_type, '-') AS email_type,
    CASE WHEN c.is_starred = 1 THEN '★ Yes' ELSE 'No' END AS starred
FROM contacts c
LEFT JOIN phone_numbers p 
    ON c.contact_id = p.contact_id AND p.is_primary = 1
LEFT JOIN email_addresses e 
    ON c.contact_id = e.contact_id AND e.is_primary = 1
WHERE c.user_id = 1
ORDER BY c.last_name ASC, c.first_name ASC;


-- =====================================================================
-- QUERY 2: Full Contact Dossier (Aggregated Data Across All Tables)
-- Uses subqueries and GROUP_CONCAT to aggregate multiple phone numbers,
-- multiple email addresses, and all group memberships into single rows.
-- =====================================================================
SELECT 
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS full_name,
    c.company,
    c.job_title,
    COALESCE(
        (SELECT GROUP_CONCAT(phone_type || ': ' || phone_number, ' | ') 
         FROM phone_numbers 
         WHERE contact_id = c.contact_id), 
        'None'
    ) AS phone_numbers,
    COALESCE(
        (SELECT GROUP_CONCAT(email_type || ': ' || email_address, ' | ') 
         FROM email_addresses 
         WHERE contact_id = c.contact_id), 
        'None'
    ) AS email_addresses,
    COALESCE(
        (SELECT GROUP_CONCAT(g.group_name, ', ') 
         FROM groups g 
         JOIN contact_group_members cgm ON g.group_id = cgm.group_id 
         WHERE cgm.contact_id = c.contact_id), 
        '(No Group)'
    ) AS groups_list
FROM contacts c
WHERE c.user_id = 1
ORDER BY c.contact_id ASC;


-- =====================================================================
-- QUERY 3: Retrieve Contacts by Specific Group
-- Fetches all contacts in the 'VIP Clients' group for User 1, including
-- their company, job title, and primary contact methods.
-- =====================================================================
SELECT 
    g.group_name,
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS contact_name,
    c.company,
    c.job_title,
    p.phone_number AS primary_phone,
    e.email_address AS primary_email
FROM groups g
INNER JOIN contact_group_members cgm ON g.group_id = cgm.group_id
INNER JOIN contacts c ON cgm.contact_id = c.contact_id
LEFT JOIN phone_numbers p ON c.contact_id = p.contact_id AND p.is_primary = 1
LEFT JOIN email_addresses e ON c.contact_id = e.contact_id AND e.is_primary = 1
WHERE g.user_id = 1 
  AND g.group_name = 'VIP Clients'
ORDER BY c.last_name ASC;


-- =====================================================================
-- QUERY 4: Universal Contact Search (Simulating Search Bar Input)
-- Searches contacts matching a query keyword (e.g. 'Quantum' or '415' or 'Elena')
-- across names, company, notes, phone numbers, and email addresses.
-- =====================================================================
SELECT DISTINCT 
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS contact_name,
    c.company,
    p.phone_number,
    e.email_address
FROM contacts c
LEFT JOIN phone_numbers p ON c.contact_id = p.contact_id
LEFT JOIN email_addresses e ON c.contact_id = e.contact_id
WHERE c.user_id = 1
  AND (
        c.first_name LIKE '%Quantum%' 
     OR c.last_name LIKE '%Quantum%'
     OR c.company LIKE '%Quantum%'
     OR c.notes LIKE '%Quantum%'
     OR p.phone_number LIKE '%Quantum%'
     OR e.email_address LIKE '%Quantum%'
  );


-- =====================================================================
-- QUERY 5: Group Statistics and Contact Counts
-- Calculates total contacts assigned to each group for a specific user,
-- utilizing a LEFT JOIN so that empty groups are also reported with count 0.
-- =====================================================================
SELECT 
    g.group_id,
    g.group_name,
    g.description,
    COUNT(cgm.contact_id) AS total_contacts
FROM groups g
LEFT JOIN contact_group_members cgm ON g.group_id = cgm.group_id
WHERE g.user_id = 1
GROUP BY g.group_id, g.group_name, g.description
ORDER BY total_contacts DESC, g.group_name ASC;


-- =====================================================================
-- QUERY 6: Identify Unorganized (Ungrouped) Contacts
-- Finds contacts that have not been assigned to any group, helping
-- the user keep their address book categorized and clean.
-- =====================================================================
SELECT 
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS unorganized_contact,
    c.company,
    c.job_title,
    c.created_at
FROM contacts c
LEFT JOIN contact_group_members cgm ON c.contact_id = cgm.contact_id
WHERE c.user_id = 1 
  AND cgm.group_id IS NULL;


-- =====================================================================
-- QUERY 7: Starred / Favorite Contacts Directory
-- Filters only high-priority/starred contacts with primary phone, email,
-- and physical office/home address.
-- =====================================================================
SELECT 
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS starred_contact,
    c.company,
    c.job_title,
    p.phone_number AS primary_phone,
    e.email_address AS primary_email,
    a.city || ', ' || COALESCE(a.state, '') || ' (' || a.country || ')' AS location
FROM contacts c
LEFT JOIN phone_numbers p ON c.contact_id = p.contact_id AND p.is_primary = 1
LEFT JOIN email_addresses e ON c.contact_id = e.contact_id AND e.is_primary = 1
LEFT JOIN addresses a ON c.contact_id = a.contact_id AND a.is_primary = 1
WHERE c.user_id = 1 
  AND c.is_starred = 1
ORDER BY c.first_name ASC;


-- =====================================================================
-- QUERY 8: Multi-Group Cross Membership
-- Identifies contacts who bridge multiple networks by belonging to more
-- than one group (e.g. colleagues who are also VIP clients or friends).
-- =====================================================================
SELECT 
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS contact_name,
    c.company,
    COUNT(cgm.group_id) AS group_count,
    GROUP_CONCAT(g.group_name, ', ') AS member_of_groups
FROM contacts c
JOIN contact_group_members cgm ON c.contact_id = cgm.contact_id
JOIN groups g ON cgm.group_id = g.group_id
WHERE c.user_id = 1
GROUP BY c.contact_id, c.first_name, c.last_name, c.company
HAVING COUNT(cgm.group_id) > 1;


-- =====================================================================
-- QUERY 9: Duplicate Contact Points Detection
-- Integrity check to detect if two different contacts share the exact
-- same phone number or email address (potential duplicate contacts).
-- =====================================================================
SELECT 
    p.phone_number,
    COUNT(DISTINCT c.contact_id) AS contacts_sharing_number,
    GROUP_CONCAT(c.first_name || ' ' || COALESCE(c.last_name, ''), ' & ') AS contact_names
FROM phone_numbers p
JOIN contacts c ON p.contact_id = c.contact_id
GROUP BY p.phone_number
HAVING COUNT(DISTINCT c.contact_id) > 1;


-- =====================================================================
-- QUERY 10: Complete User System Summary & Metrics
-- Aggregates overall database volume metrics for a specific user:
-- total contacts, starred contacts, groups, phone numbers, and emails.
-- =====================================================================
SELECT 
    u.username,
    u.first_name || ' ' || u.last_name AS user_full_name,
    (SELECT COUNT(*) FROM contacts WHERE user_id = u.user_id) AS total_contacts,
    (SELECT COUNT(*) FROM contacts WHERE user_id = u.user_id AND is_starred = 1) AS starred_contacts,
    (SELECT COUNT(*) FROM groups WHERE user_id = u.user_id) AS total_groups,
    (SELECT COUNT(*) FROM phone_numbers p JOIN contacts c ON p.contact_id = c.contact_id WHERE c.user_id = u.user_id) AS total_phone_numbers,
    (SELECT COUNT(*) FROM email_addresses e JOIN contacts c ON e.contact_id = c.contact_id WHERE c.user_id = u.user_id) AS total_email_addresses
FROM users u
WHERE u.user_id = 1;
