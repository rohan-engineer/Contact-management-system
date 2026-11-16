/**
 * Contact Management Database - SQL Runner & Query Inspector
 * Uses Node.js native `node:sqlite` (zero external dependencies required)
 */

const { DatabaseSync } = require('node:sqlite');
const fs = require('node:fs');
const path = require('node:path');

const DB_FILE = path.join(__dirname, '..', 'contact_management.db');
const SCHEMA_FILE = path.join(__dirname, '..', 'sql', '01_schema.sql');
const SEED_FILE = path.join(__dirname, '..', 'sql', '02_seed_data.sql');

function formatTable(rows) {
  if (!rows || rows.length === 0) {
    return '  (No matching records found)\n';
  }

  const columns = Object.keys(rows[0]);
  const colWidths = {};

  columns.forEach(col => {
    colWidths[col] = col.length;
  });

  rows.forEach(row => {
    columns.forEach(col => {
      const valStr = row[col] !== null && row[col] !== undefined ? String(row[col]) : 'NULL';
      if (valStr.length > colWidths[col]) {
        colWidths[col] = Math.min(valStr.length, 45); // cap wide columns
      }
    });
  });

  const border = '+' + columns.map(c => '-'.repeat(colWidths[c] + 2)).join('+') + '+';
  const header = '| ' + columns.map(c => c.padEnd(colWidths[c])).join(' | ') + ' |';

  const body = rows.map(row => {
    return '| ' + columns.map(c => {
      let val = row[c] !== null && row[c] !== undefined ? String(row[c]) : 'NULL';
      if (val.length > 45) val = val.substring(0, 42) + '...';
      return val.padEnd(colWidths[c]);
    }).join(' | ') + ' |';
  }).join('\n');

  return `${border}\n${header}\n${border}\n${body}\n${border}\n`;
}

function runDemo() {
  console.log('='.repeat(75));
  console.log(' CONTACT MANAGEMENT DATABASE - RELATIONAL DESIGN & SQL SHOWCASE');
  console.log('='.repeat(75));
  console.log(`\n[1/3] Initializing SQLite database at: ${DB_FILE}`);

  // Clean existing database to ensure fresh run
  if (fs.existsSync(DB_FILE)) {
    try {
      fs.unlinkSync(DB_FILE);
    } catch {
      // ignore
    }
  }

  const db = new DatabaseSync(DB_FILE);
  db.exec('PRAGMA foreign_keys = ON;');

  console.log('[2/3] Executing schema definition (01_schema.sql)...');
  const schemaSql = fs.readFileSync(SCHEMA_FILE, 'utf-8');
  db.exec(schemaSql);
  console.log('      Tables created: users, contacts, phone_numbers, email_addresses, addresses, groups, contact_group_members');
  console.log('      Views created: v_contact_summary, v_contact_full_details');
  console.log('      Indexes created successfully.');

  console.log('[3/3] Populating database with sample data (02_seed_data.sql)...');
  const seedSql = fs.readFileSync(SEED_FILE, 'utf-8');
  db.exec(seedSql);
  console.log('      Seeded users, contacts, phones, emails, addresses, and group mappings.\n');

  // Query showcase list
  const queries = [
    {
      title: 'Query 1: Address Book with Primary Phone & Email (User 1 - Alex Miller)',
      description: 'Retrieves all contacts with 1-to-1 primary phone & email via LEFT JOIN.',
      sql: `
        SELECT 
            c.contact_id AS id,
            c.first_name || ' ' || COALESCE(c.last_name, '') AS full_name,
            c.company,
            c.job_title,
            COALESCE(p.phone_number, 'N/A') AS primary_phone,
            COALESCE(e.email_address, 'N/A') AS primary_email,
            CASE WHEN c.is_starred = 1 THEN '★ Yes' ELSE 'No' END AS starred
        FROM contacts c
        LEFT JOIN phone_numbers p ON c.contact_id = p.contact_id AND p.is_primary = 1
        LEFT JOIN email_addresses e ON c.contact_id = e.contact_id AND e.is_primary = 1
        WHERE c.user_id = 1
        ORDER BY c.last_name ASC, c.first_name ASC;
      `
    },
    {
      title: 'Query 2: Full Contact Dossier (Aggregated Phones, Emails & Groups)',
      description: 'Aggregates multiple child records into single comma-delimited strings.',
      sql: `
        SELECT 
            c.contact_id AS id,
            c.first_name || ' ' || COALESCE(c.last_name, '') AS full_name,
            c.company,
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
      `
    },
    {
      title: 'Query 3: Filter Contacts Belonging to Group "VIP Clients"',
      description: 'Navigates many-to-many relationship using junction table contact_group_members.',
      sql: `
        SELECT 
            g.group_name,
            c.contact_id AS id,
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
      `
    },
    {
      title: 'Query 4: Universal Search Across Names, Company, Phones & Emails',
      description: 'Simulates a global search bar for keyword "Quantum".',
      sql: `
        SELECT DISTINCT 
            c.contact_id AS id,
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
      `
    },
    {
      title: 'Query 5: Group Statistics & Member Counts (Including Empty Groups)',
      description: 'LEFT JOIN aggregation ensuring groups with 0 contacts are visible.',
      sql: `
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
      `
    },
    {
      title: 'Query 6: Unorganized / Ungrouped Contacts',
      description: 'Identifies contacts with no assigned group membership.',
      sql: `
        SELECT 
            c.contact_id AS id,
            c.first_name || ' ' || COALESCE(c.last_name, '') AS unorganized_contact,
            c.company,
            c.job_title,
            c.created_at
        FROM contacts c
        LEFT JOIN contact_group_members cgm ON c.contact_id = cgm.contact_id
        WHERE c.user_id = 1 
          AND cgm.group_id IS NULL;
      `
    },
    {
      title: 'Query 7: Starred / Favorite Contacts Directory',
      description: 'Retrieves VIP starred contacts with location address details.',
      sql: `
        SELECT 
            c.contact_id AS id,
            c.first_name || ' ' || COALESCE(c.last_name, '') AS starred_contact,
            c.company,
            p.phone_number AS primary_phone,
            e.email_address AS primary_email,
            COALESCE(a.city || ', ' || COALESCE(a.state, '') || ' (' || a.country || ')', 'N/A') AS location
        FROM contacts c
        LEFT JOIN phone_numbers p ON c.contact_id = p.contact_id AND p.is_primary = 1
        LEFT JOIN email_addresses e ON c.contact_id = e.contact_id AND e.is_primary = 1
        LEFT JOIN addresses a ON c.contact_id = a.contact_id AND a.is_primary = 1
        WHERE c.user_id = 1 
          AND c.is_starred = 1
        ORDER BY c.first_name ASC;
      `
    },
    {
      title: 'Query 8: Multi-Group Cross Membership (Network Connectors)',
      description: 'Contacts assigned to more than 1 category.',
      sql: `
        SELECT 
            c.contact_id AS id,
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
      `
    },
    {
      title: 'Query 9: User System Summary & Record Metrics',
      description: 'Rollup metrics of database entities managed by User 1.',
      sql: `
        SELECT 
            u.username,
            u.first_name || ' ' || u.last_name AS user_full_name,
            (SELECT COUNT(*) FROM contacts WHERE user_id = u.user_id) AS total_contacts,
            (SELECT COUNT(*) FROM contacts WHERE user_id = u.user_id AND is_starred = 1) AS starred_contacts,
            (SELECT COUNT(*) FROM groups WHERE user_id = u.user_id) AS total_groups,
            (SELECT COUNT(*) FROM phone_numbers p JOIN contacts c ON p.contact_id = c.contact_id WHERE c.user_id = u.user_id) AS total_phones,
            (SELECT COUNT(*) FROM email_addresses e JOIN contacts c ON e.contact_id = c.contact_id WHERE c.user_id = u.user_id) AS total_emails
        FROM users u
        WHERE u.user_id = 1;
      `
    }
  ];

  queries.forEach((q, idx) => {
    console.log('━'.repeat(75));
    console.log(`[${idx + 1}/${queries.length}] ${q.title}`);
    console.log(`Goal: ${q.description}`);
    console.log('━'.repeat(75));
    try {
      const stmt = db.prepare(q.sql);
      const rows = stmt.all();
      console.log(formatTable(rows));
    } catch (err) {
      console.error('Query execution error:', err.message);
    }
  });

  db.close();
  console.log('✔ All queries executed successfully.');
  console.log(`✔ SQLite database file generated at: ${DB_FILE}`);
}

runDemo();
