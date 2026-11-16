/**
 * Contact Management Database - Web Server & REST API
 * Native Node.js HTTP server (Zero npm packages needed)
 */

const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');

const PORT = 3000;
const DB_FILE = path.join(__dirname, '..', 'contact_management.db');
const PUBLIC_DIR = path.join(__dirname, '..', 'public');

// Ensure DB exists; if not run runner initialization
if (!fs.existsSync(DB_FILE)) {
  require('./runner');
}

const db = new DatabaseSync(DB_FILE);

const server = http.createServer((req, res) => {
  const parsedUrl = new URL(req.url, `http://${req.headers.host}`);
  const pathname = parsedUrl.pathname;

  // CORS headers
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');

  if (req.method === 'OPTIONS') {
    res.writeHead(204);
    res.end();
    return;
  }

  // API Endpoints
  if (pathname === '/api/contacts') {
    const search = parsedUrl.searchParams.get('q') || '';
    const group = parsedUrl.searchParams.get('group') || '';

    let sql = `
      SELECT 
        c.contact_id,
        c.first_name,
        c.last_name,
        c.company,
        c.job_title,
        c.is_starred,
        c.notes,
        p.phone_number AS primary_phone,
        p.phone_type AS primary_phone_type,
        e.email_address AS primary_email,
        e.email_type AS primary_email_type,
        COALESCE(
          (SELECT GROUP_CONCAT(g2.group_name, ', ') 
           FROM groups g2 
           JOIN contact_group_members cgm2 ON g2.group_id = cgm2.group_id 
           WHERE cgm2.contact_id = c.contact_id), 
          'Unassigned'
        ) AS groups
      FROM contacts c
      LEFT JOIN phone_numbers p ON c.contact_id = p.contact_id AND p.is_primary = 1
      LEFT JOIN email_addresses e ON c.contact_id = e.contact_id AND e.is_primary = 1
      WHERE c.user_id = 1
    `;

    const params = [];
    if (group && group !== 'all') {
      sql += ` AND c.contact_id IN (
        SELECT cgm.contact_id 
        FROM contact_group_members cgm 
        JOIN groups g ON cgm.group_id = g.group_id 
        WHERE g.group_name = ?
      )`;
      params.push(group);
    }

    if (search.trim()) {
      sql += ` AND (
        c.first_name LIKE ? OR 
        c.last_name LIKE ? OR 
        c.company LIKE ? OR 
        c.job_title LIKE ? OR 
        c.contact_id IN (SELECT contact_id FROM phone_numbers WHERE phone_number LIKE ?) OR
        c.contact_id IN (SELECT contact_id FROM email_addresses WHERE email_address LIKE ?)
      )`;
      const wild = `%${search.trim()}%`;
      params.push(wild, wild, wild, wild, wild, wild);
    }

    sql += ' ORDER BY c.last_name ASC, c.first_name ASC';

    try {
      const stmt = db.prepare(sql);
      const rows = stmt.all(...params);
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ success: true, contacts: rows }));
    } catch (err) {
      res.writeHead(500, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ success: false, error: err.message }));
    }
    return;
  }

  if (pathname === '/api/groups') {
    try {
      const stmt = db.prepare(`
        SELECT 
          g.group_id,
          g.group_name,
          g.description,
          COUNT(cgm.contact_id) as contact_count
        FROM groups g
        LEFT JOIN contact_group_members cgm ON g.group_id = cgm.group_id
        WHERE g.user_id = 1
        GROUP BY g.group_id, g.group_name, g.description
        ORDER BY g.group_name ASC
      `);
      const rows = stmt.all();
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ success: true, groups: rows }));
    } catch (err) {
      res.writeHead(500, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ success: false, error: err.message }));
    }
    return;
  }

  if (pathname === '/api/query' && req.method === 'POST') {
    let body = '';
    req.on('data', chunk => body += chunk);
    req.on('end', () => {
      try {
        const payload = JSON.parse(body);
        const queryText = (payload.sql || '').trim();

        // Safety check: allow read queries
        if (!/^\s*(SELECT|PRAGMA|EXPLAIN)\b/i.test(queryText)) {
          res.writeHead(400, { 'Content-Type': 'application/json' });
          res.end(JSON.stringify({ success: false, error: 'Only SELECT / PRAGMA inspection queries are allowed in web demo.' }));
          return;
        }

        const stmt = db.prepare(queryText);
        const rows = stmt.all();
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ success: true, rows, count: rows.length }));
      } catch (err) {
        res.writeHead(400, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ success: false, error: err.message }));
      }
    });
    return;
  }

  // Static File Serving
  let filePath = path.join(PUBLIC_DIR, pathname === '/' ? 'index.html' : pathname);
  if (!fs.existsSync(filePath)) {
    filePath = path.join(PUBLIC_DIR, 'index.html');
  }

  const ext = path.extname(filePath);
  const mimeTypes = {
    '.html': 'text/html',
    '.css': 'text/css',
    '.js': 'text/javascript',
    '.json': 'application/json'
  };

  try {
    const data = fs.readFileSync(filePath);
    res.writeHead(200, { 'Content-Type': mimeTypes[ext] || 'text/plain' });
    res.end(data);
  } catch (err) {
    res.writeHead(404, { 'Content-Type': 'text/plain' });
    res.end('Not Found');
  }
});

server.listen(PORT, () => {
  console.log(`\n=======================================================`);
  console.log(`🚀 Contact Management Database UI running!`);
  console.log(`👉 Open http://localhost:${PORT} in your web browser`);
  console.log(`=======================================================\n`);
});
