const express = require('express');
const cors = require('cors');
const path = require('path');
require('dotenv').config();
const pool = require('./db');

const app = express();
const PORT = Number(process.env.PORT || 3000);

app.use(cors());
app.use(express.json());

// Serve grid-daily.html as the main entry point
app.get('/', (req, res) => {
  res.sendFile(path.join(__dirname, 'grid-daily.html'));
});
app.use(express.static(__dirname));

// Health check
app.get('/api/health', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT DATABASE() AS db, VERSION() AS version');
    res.json({ ok: true, ...rows[0] });
  } catch (err) {
    res.status(500).json({ ok: false, error: err.message });
  }
});

// ---------------- USERS ----------------
app.get('/api/users', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM users ORDER BY user_id');
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.post('/api/users', async (req, res) => {
  const { full_name, email, phone, upi_id } = req.body;
  try {
    const [r] = await pool.query(
      'INSERT INTO users (full_name, email, phone, upi_id) VALUES (?, ?, ?, ?)',
      [full_name, email, phone, upi_id || null]
    );
    res.status(201).json({ user_id: r.insertId, full_name, email, phone, upi_id });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ---------------- DESTINATIONS ----------------
app.get('/api/destinations', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM destinations ORDER BY city');
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.post('/api/destinations', async (req, res) => {
  const { city, state_or_country, category } = req.body;
  try {
    const [r] = await pool.query(
      'INSERT INTO destinations (city, state_or_country, category) VALUES (?, ?, ?)',
      [city, state_or_country, category]
    );
    res.status(201).json({ destination_id: r.insertId, city, state_or_country, category });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ---------------- TRIPS (Search & Filter + CRUD) ----------------
app.get('/api/trips', async (req, res) => {
  const { search = '', status = '' } = req.query;
  try {
    let sql = `
      SELECT t.*, u.full_name AS organizer_name,
             COALESCE((SELECT SUM(e.amount) FROM expenses e WHERE e.trip_id = t.trip_id), 0.00) AS total_spent,
             (SELECT COUNT(*) FROM trip_members tm WHERE tm.trip_id = t.trip_id AND tm.invitation_status = 'Accepted') AS member_count
      FROM trips t
      JOIN users u ON t.created_by = u.user_id
      WHERE 1=1
    `;
    const params = [];
    if (search.trim()) {
      sql += ' AND (t.trip_name LIKE ? OR t.description LIKE ? OR u.full_name LIKE ?)';
      const like = `%${search.trim()}%`;
      params.push(like, like, like);
    }
    if (status.trim()) {
      sql += ' AND t.trip_status = ?';
      params.push(status.trim());
    }
    sql += ' ORDER BY t.start_date DESC';
    const [rows] = await pool.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.post('/api/trips', async (req, res) => {
  const { trip_name, description, start_date, end_date, estimated_budget, created_by } = req.body;
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [r] = await conn.query(
      `INSERT INTO trips (trip_name, description, start_date, end_date, estimated_budget, trip_status, created_by)
       VALUES (?, ?, ?, ?, ?, 'Planned', ?)`,
      [trip_name, description || null, start_date, end_date, Number(estimated_budget || 0), Number(created_by)]
    );
    const tripId = r.insertId;
    await conn.query(
      `INSERT INTO trip_members (trip_id, user_id, role, invitation_status, joined_at)
       VALUES (?, ?, 'Organizer', 'Accepted', NOW())`,
      [tripId, Number(created_by)]
    );
    await conn.commit();
    res.status(201).json({ trip_id: tripId });
  } catch (err) {
    await conn.rollback();
    res.status(400).json({ error: err.message });
  } finally {
    conn.release();
  }
});

app.patch('/api/trips/:id/status', async (req, res) => {
  const { trip_status } = req.body;
  try {
    await pool.query('UPDATE trips SET trip_status = ? WHERE trip_id = ?', [trip_status, req.params.id]);
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.delete('/api/trips/:id', async (req, res) => {
  try {
    await pool.query('DELETE FROM trips WHERE trip_id = ?', [req.params.id]);
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ---------------- FULL TRIP DETAILS ----------------
app.get('/api/trips/:id/details', async (req, res) => {
  const tripId = req.params.id;
  try {
    const [[trip]] = await pool.query(
      `SELECT t.*, u.full_name AS organizer_name FROM trips t JOIN users u ON t.created_by = u.user_id WHERE t.trip_id = ?`,
      [tripId]
    );
    if (!trip) return res.status(404).json({ error: 'Trip not found' });

    const [destinations] = await pool.query(
      `SELECT td.*, d.city, d.state_or_country, d.category
       FROM trip_destinations td
       JOIN destinations d ON td.destination_id = d.destination_id
       WHERE td.trip_id = ? ORDER BY td.visit_order`,
      [tripId]
    );

    const [members] = await pool.query(
      `SELECT tm.*, u.full_name, u.email, u.upi_id
       FROM trip_members tm
       JOIN users u ON tm.user_id = u.user_id
       WHERE tm.trip_id = ? ORDER BY FIELD(tm.role, 'Organizer', 'Member'), u.full_name`,
      [tripId]
    );

    const [activities] = await pool.query(
      `SELECT ia.*, d.city
       FROM itinerary_activities ia
       JOIN destinations d ON ia.destination_id = d.destination_id
       WHERE ia.trip_id = ? ORDER BY ia.activity_date, ia.start_time`,
      [tripId]
    );

    const [bookings] = await pool.query(
      `SELECT b.*, u.full_name AS booked_by_name
       FROM bookings b
       JOIN users u ON b.booked_by = u.user_id
       WHERE b.trip_id = ? ORDER BY b.check_in_or_depart`,
      [tripId]
    );

    const [expenses] = await pool.query(
      `SELECT e.*, u.full_name AS paid_by_name
       FROM expenses e
       JOIN users u ON e.paid_by = u.user_id
       WHERE e.trip_id = ? ORDER BY e.expense_date DESC, e.expense_id DESC`,
      [tripId]
    );

    const [splits] = await pool.query(
      `SELECT es.*, e.title AS expense_title, e.paid_by, payer.full_name AS paid_by_name,
              debtor.full_name AS member_name, (es.owed_amount - es.paid_amount) AS balance_due
       FROM expense_splits es
       JOIN expenses e ON es.expense_id = e.expense_id
       JOIN users payer ON e.paid_by = payer.user_id
       JOIN users debtor ON es.user_id = debtor.user_id
       WHERE e.trip_id = ? ORDER BY es.settlement_status, balance_due DESC`,
      [tripId]
    );

    const [balances] = await pool.query(
      `SELECT u.user_id, u.full_name,
              COALESCE((SELECT SUM(e.amount) FROM expenses e WHERE e.trip_id = ? AND e.paid_by = u.user_id), 0.00) AS total_paid,
              COALESCE((SELECT SUM(es.owed_amount) FROM expense_splits es JOIN expenses e ON es.expense_id = e.expense_id WHERE e.trip_id = ? AND es.user_id = u.user_id), 0.00) AS total_share,
              COALESCE((SELECT SUM(es.owed_amount - es.paid_amount) FROM expense_splits es JOIN expenses e ON es.expense_id = e.expense_id WHERE e.trip_id = ? AND es.user_id = u.user_id AND es.settlement_status <> 'Settled'), 0.00) AS pending_to_pay
       FROM trip_members tm
       JOIN users u ON tm.user_id = u.user_id
       WHERE tm.trip_id = ? AND tm.invitation_status = 'Accepted'`,
      [tripId, tripId, tripId, tripId]
    );

    res.json({ trip, destinations, members, activities, bookings, expenses, splits, balances });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ---------------- TRIP DESTINATIONS ----------------
app.post('/api/trip-destinations', async (req, res) => {
  const { trip_id, destination_id, arrival_date, departure_date, visit_order, notes } = req.body;
  try {
    const [r] = await pool.query(
      `INSERT INTO trip_destinations (trip_id, destination_id, arrival_date, departure_date, visit_order, notes)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [trip_id, destination_id, arrival_date, departure_date, Number(visit_order || 1), notes || null]
    );
    res.status(201).json({ trip_dest_id: r.insertId });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.delete('/api/trip-destinations/:id', async (req, res) => {
  try {
    await pool.query('DELETE FROM trip_destinations WHERE trip_dest_id = ?', [req.params.id]);
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ---------------- MEMBERS, INVITATIONS & REVIEWS ----------------
app.post('/api/members/invite', async (req, res) => {
  const { trip_id, user_id, role = 'Member' } = req.body;
  try {
    const [r] = await pool.query(
      `INSERT INTO trip_members (trip_id, user_id, role, invitation_status)
       VALUES (?, ?, ?, 'Pending')`,
      [trip_id, user_id, role]
    );
    res.status(201).json({ member_id: r.insertId });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.patch('/api/members/:id/respond', async (req, res) => {
  const { invitation_status } = req.body;
  try {
    await pool.query(
      `UPDATE trip_members
       SET invitation_status = ?, joined_at = IF(? = 'Accepted', NOW(), NULL)
       WHERE member_id = ?`,
      [invitation_status, invitation_status, req.params.id]
    );
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.patch('/api/members/:id/review', async (req, res) => {
  const { review_rating, review_comment } = req.body;
  try {
    await pool.query(
      `UPDATE trip_members
       SET review_rating = ?, review_comment = ?, reviewed_at = NOW()
       WHERE member_id = ?`,
      [Number(review_rating), review_comment || null, req.params.id]
    );
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ---------------- ITINERARY ACTIVITIES ----------------
app.post('/api/activities', async (req, res) => {
  const { trip_id, destination_id, activity_title, activity_date, start_time, estimated_cost } = req.body;
  try {
    const [r] = await pool.query(
      `INSERT INTO itinerary_activities (trip_id, destination_id, activity_title, activity_date, start_time, estimated_cost)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [trip_id, destination_id, activity_title, activity_date, start_time || null, Number(estimated_cost || 0)]
    );
    res.status(201).json({ activity_id: r.insertId });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.patch('/api/activities/:id/status', async (req, res) => {
  const { status } = req.body;
  try {
    await pool.query('UPDATE itinerary_activities SET status = ? WHERE activity_id = ?', [status, req.params.id]);
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.delete('/api/activities/:id', async (req, res) => {
  try {
    await pool.query('DELETE FROM itinerary_activities WHERE activity_id = ?', [req.params.id]);
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ---------------- BOOKINGS ----------------
app.post('/api/bookings', async (req, res) => {
  const { trip_id, booked_by, booking_type, provider_name, reference_code, check_in_or_depart, check_out_or_arrive, total_cost } = req.body;
  try {
    const [r] = await pool.query(
      `INSERT INTO bookings (trip_id, booked_by, booking_type, provider_name, reference_code, check_in_or_depart, check_out_or_arrive, total_cost)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [trip_id, booked_by, booking_type, provider_name, reference_code || null, check_in_or_depart, check_out_or_arrive, Number(total_cost)]
    );
    res.status(201).json({ booking_id: r.insertId });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.patch('/api/bookings/:id/status', async (req, res) => {
  const { booking_status } = req.body;
  try {
    await pool.query('UPDATE bookings SET booking_status = ? WHERE booking_id = ?', [booking_status, req.params.id]);
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.delete('/api/bookings/:id', async (req, res) => {
  try {
    await pool.query('DELETE FROM bookings WHERE booking_id = ?', [req.params.id]);
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ---------------- EXPENSES + SPLITS (ACID TRANSACTION) ----------------
app.post('/api/expenses', async (req, res) => {
  const { trip_id, paid_by, title, category, amount, expense_date, split_user_ids } = req.body;
  const totalAmount = Number(amount);
  if (!Array.isArray(split_user_ids) || split_user_ids.length === 0) {
    return res.status(400).json({ error: 'Select at least one member to split the expense.' });
  }

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();

    const [expRes] = await conn.query(
      `INSERT INTO expenses (trip_id, paid_by, title, category, amount, expense_date)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [trip_id, paid_by, title, category, totalAmount, expense_date]
    );
    const expenseId = expRes.insertId;

    const count = split_user_ids.length;
    const baseShare = Math.floor((totalAmount / count) * 100) / 100;
    let remainder = Math.round((totalAmount - baseShare * count) * 100) / 100;

    for (let i = 0; i < count; i++) {
      const uid = Number(split_user_ids[i]);
      const share = i === 0 ? Math.round((baseShare + remainder) * 100) / 100 : baseShare;
      const isPayer = uid === Number(paid_by);
      await conn.query(
        `INSERT INTO expense_splits (expense_id, user_id, owed_amount, paid_amount, settlement_status, settled_at)
         VALUES (?, ?, ?, ?, ?, ${isPayer ? 'NOW()' : 'NULL'})`,
        [expenseId, uid, share, isPayer ? share : 0.00, isPayer ? 'Settled' : 'Pending']
      );
    }

    await conn.commit();
    res.status(201).json({ expense_id: expenseId });
  } catch (err) {
    await conn.rollback();
    res.status(400).json({ error: err.message });
  } finally {
    conn.release();
  }
});

app.patch('/api/splits/:id/settle', async (req, res) => {
  try {
    await pool.query(
      `UPDATE expense_splits
       SET paid_amount = owed_amount, settlement_status = 'Settled', settled_at = NOW()
       WHERE split_id = ?`,
      [req.params.id]
    );
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// ---------------- REPORTS & OVERVIEW ----------------
app.get('/api/reports/overview', async (req, res) => {
  try {
    const [[stats]] = await pool.query(`
      SELECT
        (SELECT COUNT(*) FROM users) AS total_users,
        (SELECT COUNT(*) FROM trips) AS total_trips,
        (SELECT COALESCE(SUM(amount), 0) FROM expenses) AS total_expenditure,
        (SELECT COALESCE(SUM(owed_amount - paid_amount), 0) FROM expense_splits WHERE settlement_status <> 'Settled') AS total_pending
    `);

    const [pendingBalances] = await pool.query(`
      SELECT u.user_id, u.full_name, u.upi_id,
             SUM(es.owed_amount - es.paid_amount) AS total_owed
      FROM expense_splits es
      JOIN users u ON es.user_id = u.user_id
      WHERE es.settlement_status <> 'Settled'
      GROUP BY u.user_id, u.full_name, u.upi_id
      HAVING total_owed > 0
      ORDER BY total_owed DESC
    `);

    const [categoryBreakdown] = await pool.query(`
      SELECT category, COUNT(*) AS count, SUM(amount) AS total
      FROM expenses
      GROUP BY category
      ORDER BY total DESC
    `);

    const [reviews] = await pool.query(`
      SELECT t.trip_name, u.full_name, tm.review_rating, tm.review_comment
      FROM trip_members tm
      JOIN trips t ON tm.trip_id = t.trip_id
      JOIN users u ON tm.user_id = u.user_id
      WHERE tm.review_rating IS NOT NULL
      ORDER BY tm.reviewed_at DESC
    `);

    res.json({ stats, pendingBalances, categoryBreakdown, reviews });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Preset DBMS viva queries
app.get('/api/reports/preset/:key', async (req, res) => {
  const queries = {
    budget: `SELECT t.trip_name, t.trip_status, t.estimated_budget,
                    COALESCE(SUM(e.amount), 0) AS actual_spent,
                    (t.estimated_budget - COALESCE(SUM(e.amount), 0)) AS remaining
             FROM trips t LEFT JOIN expenses e ON t.trip_id = e.trip_id
             GROUP BY t.trip_id, t.trip_name, t.trip_status, t.estimated_budget
             ORDER BY actual_spent DESC`,
    owes: `SELECT t.trip_name, e.title AS expense, payer.full_name AS paid_by,
                  debtor.full_name AS owes_member, (es.owed_amount - es.paid_amount) AS balance_due
           FROM expense_splits es
           JOIN expenses e ON es.expense_id = e.expense_id
           JOIN trips t ON e.trip_id = t.trip_id
           JOIN users payer ON e.paid_by = payer.user_id
           JOIN users debtor ON es.user_id = debtor.user_id
           WHERE es.settlement_status <> 'Settled'
           ORDER BY balance_due DESC`,
    above_avg: `SELECT e.expense_id, t.trip_name, e.title, e.category, e.amount
                FROM expenses e JOIN trips t ON e.trip_id = t.trip_id
                WHERE e.amount > (SELECT AVG(amount) FROM expenses)
                ORDER BY e.amount DESC`,
    multi_trip: `SELECT u.full_name, COUNT(tm.trip_id) AS trips_joined,
                        GROUP_CONCAT(t.trip_name SEPARATOR ' | ') AS trips
                 FROM users u
                 JOIN trip_members tm ON u.user_id = tm.user_id
                 JOIN trips t ON tm.trip_id = t.trip_id
                 WHERE tm.invitation_status = 'Accepted'
                 GROUP BY u.user_id, u.full_name
                 HAVING COUNT(tm.trip_id) >= 2
                 ORDER BY trips_joined DESC`
  };
  const sql = queries[req.params.key];
  if (!sql) return res.status(400).json({ error: 'Unknown preset query' });
  try {
    const [rows] = await pool.query(sql);
    res.json({ sql: sql.replace(/\s+/g, ' ').trim(), rows });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.listen(PORT, () => {
  console.log(`Tripster server running at http://localhost:${PORT}`);
});
