# 📇 Contact Management Database System (SQL & Relational Design)

A comprehensive relational database design and SQL project modeling a multi-user Contact Management System (Address Book / CRM). It models relationships across **users**, **contacts**, **phone numbers**, **email addresses**, **physical addresses**, and **contact groups**, accompanied by a suite of analytical and operational SQL queries.

### Quick Highlights
- **Strict 3NF Relational Schema:** 7 normalized tables (`users`, `contacts`, `phone_numbers`, `email_addresses`, `addresses`, `groups`, `contact_group_members`) with cascading FKs and composite B-Tree indexes.
- **Account-Scoped Duplicate Review Engine (`duplicate_review.py`):** Deterministic candidate ranking across shared phone numbers, emails, and normalized names (`5/5` passing regression tests in `test_duplicate_review.py`).
- **10 Analytical SQL Queries & Web Runner:** Reproducible SQLite seeding + Node.js web inspector.


---

## 📋 Table of Contents
1. [Project Overview](#-project-overview)
2. [Entity-Relationship Diagram (ERD)](#-entity-relationship-diagram-erd)
3. [Relational Schema Design & Normalization](#-relational-schema-design--normalization)
4. [Tables & Data Dictionary](#-tables--data-dictionary)
5. [Developed SQL Queries](#-developed-sql-queries)
6. [Database Views](#-database-views)
7. [Getting Started & How to Run](#-getting-started--how-to-run)
8. [Cross-Platform Compatibility](#-cross-platform-compatibility)

---

## 🌟 Project Overview

In a real-world contact management system, a contact rarely has just one phone number or one email. Furthermore, contacts belong to multiple overlapping circles (e.g., *Family*, *Coworkers*, *VIP Clients*), and contacts must be owned securely by independent users. 

This project solves these relational requirements through:
- **1-to-Many Relationships**: Supporting multiple categorized phone numbers (`Mobile`, `Work`, `Home`) and email addresses (`Personal`, `Work`) per contact.
- **Many-to-Many Relationships**: Associating contacts with groups via a dedicated junction table (`contact_group_members`).
- **Referential Integrity**: Implementing strict Foreign Keys with `ON DELETE CASCADE` and `ON UPDATE CASCADE`.
- **Performance Optimization**: B-Tree indexes on foreign keys, search columns, and composite contact names.
- **Query Suite**: 10 production-grade SQL queries demonstrating multi-table joins, subqueries, `GROUP_CONCAT` aggregations, filtering, and statistical rollups.

---

## 📐 Entity-Relationship Diagram (ERD)

```mermaid
erDiagram
    USERS ||--o{ CONTACTS : "owns (1:N)"
    USERS ||--o{ GROUPS : "creates (1:N)"
    CONTACTS ||--o{ PHONE_NUMBERS : "has (1:N)"
    CONTACTS ||--o{ EMAIL_ADDRESSES : "has (1:N)"
    CONTACTS ||--o{ ADDRESSES : "has (1:N)"
    CONTACTS ||--o{ CONTACT_GROUP_MEMBERS : "tagged in (N:M)"
    GROUPS ||--o{ CONTACT_GROUP_MEMBERS : "contains (N:M)"

    USERS {
        int user_id PK
        string username UK
        string email UK
        string password_hash
        string first_name
        string last_name
        timestamp created_at
    }

    CONTACTS {
        int contact_id PK
        int user_id FK
        string first_name
        string last_name
        string company
        string job_title
        text notes
        boolean is_starred
        timestamp created_at
    }

    PHONE_NUMBERS {
        int phone_id PK
        int contact_id FK
        string phone_type
        string phone_number
        boolean is_primary
    }

    EMAIL_ADDRESSES {
        int email_id PK
        int contact_id FK
        string email_type
        string email_address
        boolean is_primary
    }

    ADDRESSES {
        int address_id PK
        int contact_id FK
        string address_type
        string street
        string city
        string state
        string postal_code
        string country
        boolean is_primary
    }

    GROUPS {
        int group_id PK
        int user_id FK
        string group_name
        string description
    }

    CONTACT_GROUP_MEMBERS {
        int contact_id PK, FK
        int group_id PK, FK
        timestamp added_at
    }
```

---

## 🧩 Relational Schema Design & Normalization

The schema has been designed following **Third Normal Form (3NF)**:

1. **First Normal Form (1NF)**:
   - Each column holds atomic (indivisible) values. No comma-delimited strings stored in table cells.
   - Repeating groups (e.g., `phone1`, `phone2`, `phone3`) are eliminated by isolating phone numbers and emails into dedicated child tables.
   - Primary keys uniquely identify every row.

2. **Second Normal Form (2NF)**:
   - All non-key attributes are fully functionally dependent on the entire primary key.
   - In the junction table `contact_group_members`, the composite key is `(contact_id, group_id)`, and `added_at` depends on the combination.

3. **Third Normal Form (3NF)**:
   - No transitive functional dependencies ($X \to Y \to Z$). Contact attributes depend only on `contact_id`, not on group or user attributes.

---

## 📊 Tables & Data Dictionary

| Table Name | Description | Cardinality | Key Constraints |
|---|---|---|---|
| `users` | System accounts / address book owners | 1 per user | `PRIMARY KEY (user_id)`, `UNIQUE (username)`, `UNIQUE (email)` |
| `contacts` | Core contact directory entries | N per user | `PRIMARY KEY (contact_id)`, `FOREIGN KEY (user_id) REFERENCES users(user_id)` |
| `phone_numbers` | Categorized phone numbers | N per contact | `PRIMARY KEY (phone_id)`, `CHECK (phone_type IN ('Mobile', 'Home', 'Work', ...))` |
| `email_addresses` | Categorized email addresses | N per contact | `PRIMARY KEY (email_id)`, `CHECK (email_type IN ('Personal', 'Work', ...))` |
| `addresses` | Physical & mailing addresses | N per contact | `PRIMARY KEY (address_id)`, `CHECK (address_type IN ('Home', 'Work', ...))` |
| `groups` | User-defined contact categories / tags | N per user | `PRIMARY KEY (group_id)`, `UNIQUE (user_id, group_name)` |
| `contact_group_members` | Many-to-many junction table | N to M | `PRIMARY KEY (contact_id, group_id)`, Foreign keys to `contacts` & `groups` |

---

## 🔍 Developed SQL Queries

All queries are located in [`sql/03_queries.sql`](sql/03_queries.sql). Below is a summary of the key queries:

### 1. Address Book Directory with Primary Phone & Email
Retrieves contacts with their designated primary phone number and email address using `LEFT JOIN`:
```sql
SELECT 
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS full_name,
    c.company,
    c.job_title,
    COALESCE(p.phone_number, 'N/A') AS primary_phone,
    COALESCE(e.email_address, 'N/A') AS primary_email
FROM contacts c
LEFT JOIN phone_numbers p ON c.contact_id = p.contact_id AND p.is_primary = 1
LEFT JOIN email_addresses e ON c.contact_id = e.contact_id AND e.is_primary = 1
WHERE c.user_id = 1
ORDER BY c.last_name ASC;
```

### 2. Full Contact Dossier (Aggregated Multi-Table View)
Combines multiple phone numbers, emails, and group labels into consolidated rows using `GROUP_CONCAT`:
```sql
SELECT 
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS full_name,
    c.company,
    COALESCE(
        (SELECT GROUP_CONCAT(phone_type || ': ' || phone_number, ' | ') 
         FROM phone_numbers WHERE contact_id = c.contact_id), 'None'
    ) AS phone_numbers,
    COALESCE(
        (SELECT GROUP_CONCAT(email_type || ': ' || email_address, ' | ') 
         FROM email_addresses WHERE contact_id = c.contact_id), 'None'
    ) AS email_addresses,
    COALESCE(
        (SELECT GROUP_CONCAT(g.group_name, ', ') 
         FROM groups g 
         JOIN contact_group_members cgm ON g.group_id = cgm.group_id 
         WHERE cgm.contact_id = c.contact_id), '(No Group)'
    ) AS groups_list
FROM contacts c
WHERE c.user_id = 1;
```

### 3. Filter Contacts by Group Membership
Fetches all contacts belonging to the **'VIP Clients'** group:
```sql
SELECT 
    g.group_name,
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS contact_name,
    c.company,
    p.phone_number AS primary_phone,
    e.email_address AS primary_email
FROM groups g
INNER JOIN contact_group_members cgm ON g.group_id = cgm.group_id
INNER JOIN contacts c ON cgm.contact_id = c.contact_id
LEFT JOIN phone_numbers p ON c.contact_id = p.contact_id AND p.is_primary = 1
LEFT JOIN email_addresses e ON c.contact_id = e.contact_id AND e.is_primary = 1
WHERE g.user_id = 1 AND g.group_name = 'VIP Clients'
ORDER BY c.last_name ASC;
```

### 4. Universal Search Across Multiple Attributes
Simulates a global search bar matching keywords against names, company, notes, phone, or email:
```sql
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
     OR p.phone_number LIKE '%Quantum%'
     OR e.email_address LIKE '%Quantum%'
  );
```

### 5. Group Statistics & Member Counts (Including Empty Groups)
Uses `LEFT JOIN` and `COUNT(cgm.contact_id)` to ensure groups with 0 contacts are still listed:
```sql
SELECT 
    g.group_id,
    g.group_name,
    g.description,
    COUNT(cgm.contact_id) AS total_contacts
FROM groups g
LEFT JOIN contact_group_members cgm ON g.group_id = cgm.group_id
WHERE g.user_id = 1
GROUP BY g.group_id, g.group_name, g.description
ORDER BY total_contacts DESC;
```

### 6. Unorganized / Ungrouped Contacts
Finds contacts that have not been assigned to any category (`cgm.group_id IS NULL`):
```sql
SELECT 
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS unorganized_contact,
    c.company,
    c.job_title
FROM contacts c
LEFT JOIN contact_group_members cgm ON c.contact_id = cgm.contact_id
WHERE c.user_id = 1 AND cgm.group_id IS NULL;
```

### 7. Multi-Group Connectors (`HAVING COUNT > 1`)
Identifies individuals who bridge multiple networks (e.g. colleagues who are also VIP clients):
```sql
SELECT 
    c.contact_id,
    c.first_name || ' ' || COALESCE(c.last_name, '') AS contact_name,
    COUNT(cgm.group_id) AS group_count,
    GROUP_CONCAT(g.group_name, ', ') AS member_of_groups
FROM contacts c
JOIN contact_group_members cgm ON c.contact_id = cgm.contact_id
JOIN groups g ON cgm.group_id = g.group_id
WHERE c.user_id = 1
GROUP BY c.contact_id, c.first_name, c.last_name
HAVING COUNT(cgm.group_id) > 1;
```

---

## 🪟 Database Views

Two pre-configured database views are created in `01_schema.sql` for convenient reporting:
1. `v_contact_summary`: Pre-joins contacts with their primary phone and email.
2. `v_contact_full_details`: Consolidates all phones, emails, and group labels into formatted single rows.

---

## 🚀 Getting Started & How to Run

### Option 1: Terminal Query Runner (CLI)
Runs schema creation, seeds test data, and prints tabular output for all queries:
```bash
npm run query
# or: node src/runner.js
```

### Option 2: Interactive Web UI & Live SQL Playground
Starts a lightweight local HTTP server with an interactive web browser interface:
```bash
npm start
# or: node src/web_server.js
```
Then navigate to: **`http://localhost:3000`** in your browser.

Features of the Web UI:
- **Contacts Directory**: Dynamic search bar, real-time group filtering (`All`, `Family`, `Tech Colleagues`, `VIP Clients`).
- **Interactive SQL Playground**: Run any custom `SELECT` statement or pick from 9 query presets with live table rendering.
- **Relational Schema Viewer**: Visual ASCII ERD and design notes.

---

## 🌐 Cross-Platform Compatibility

The SQL written in [`sql/01_schema.sql`](sql/01_schema.sql), [`sql/02_seed_data.sql`](sql/02_seed_data.sql), and [`sql/03_queries.sql`](sql/03_queries.sql) adheres to standard ANSI SQL:
- **SQLite**: Works out-of-the-box (uses native `node:sqlite` or any SQLite CLI / DB Browser for SQLite).
- **MySQL / MariaDB**: Compatible. Replace `AUTOINCREMENT` with `AUTO_INCREMENT`.
- **PostgreSQL**: Compatible. Replace `INTEGER PRIMARY KEY AUTOINCREMENT` with `SERIAL PRIMARY KEY` or `GENERATED ALWAYS AS IDENTITY`. Replace `GROUP_CONCAT` with `STRING_AGG(..., ', ')`.
#
