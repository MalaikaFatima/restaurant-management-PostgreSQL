from flask import Flask, render_template, request, redirect, url_for, session, flash
import psycopg2
import psycopg2.extras

app = Flask(__name__)
app.secret_key = 'restaurant_secret_2024'

DB_CONFIG = {
    'host':     'localhost',
    'database': 'restaurant_system',
    'user':     'postgres',
    'password': 'postgre12345',
    'port':     5432
}

def get_db():
    return psycopg2.connect(**DB_CONFIG)

# ── Login ────────────────────────────────────────────────────
@app.route('/', methods=['GET', 'POST'])
def login():
    if request.method == 'POST':
        username = request.form.get('username')
        password = request.form.get('password')
        credentials = {'manager': 'manager123', 'cashier': 'cashier123', 'chef': 'chef123'}
        if username in credentials and credentials[username] == password:
            session['user'] = username
            return redirect(url_for('menu'))
        flash('Invalid credentials.', 'danger')
    return render_template('login.html')

@app.route('/logout')
def logout():
    session.clear()
    return redirect(url_for('login'))

# ── Menu ─────────────────────────────────────────────────────
@app.route('/menu')
def menu():
    if 'user' not in session:
        return redirect(url_for('login'))
    conn   = get_db()
    cursor = conn.cursor(cursor_factory=psycopg2.extras.DictCursor)
    cursor.execute("SELECT * FROM menu_items WHERE is_available = TRUE ORDER BY category, item_name")
    items  = cursor.fetchall()
    cursor.close(); conn.close()
    return render_template('menu.html', items=items, user=session['user'])

# ── Add Menu Item ─────────────────────────────────────────────
@app.route('/add_menu_item', methods=['POST'])
def add_menu_item():
    if 'user' not in session:
        return redirect(url_for('login'))
    name     = request.form.get('item_name', '').strip()
    category = request.form.get('category', '').strip()
    price    = request.form.get('price', '').strip()
    if not name or not category or not price:
        flash('Sab fields zaroori hain.', 'danger')
        return redirect(url_for('menu'))
    try:
        conn = get_db(); cursor = conn.cursor()
        cursor.execute("INSERT INTO menu_items (item_name, category, price) VALUES (%s, %s, %s)",
                       (name, category, float(price)))
        conn.commit(); cursor.close(); conn.close()
        flash(f'"{name}" menu mein add ho gaya!', 'success')
    except Exception as e:
        flash(f'Error: {str(e)}', 'danger')
    return redirect(url_for('menu'))

# ── Add Customer ──────────────────────────────────────────────
@app.route('/add_customer', methods=['POST'])
def add_customer():
    if 'user' not in session:
        return redirect(url_for('login'))
    name  = request.form.get('name', '').strip()
    phone = request.form.get('phone', '').strip()
    email = request.form.get('email', '').strip() or None
    if not name or not phone:
        flash('Name aur phone zaroori hai.', 'danger')
        return redirect(url_for('place_order'))
    try:
        conn = get_db(); cursor = conn.cursor()
        cursor.execute("INSERT INTO customers (name, phone, email) VALUES (%s, %s, %s)", (name, phone, email))
        conn.commit(); cursor.close(); conn.close()
        flash(f'Customer "{name}" add ho gaya!', 'success')
    except Exception as e:
        flash(f'Error: {str(e)}', 'danger')
    return redirect(url_for('place_order'))

# ── Place Order ───────────────────────────────────────────────
@app.route('/place_order', methods=['GET', 'POST'])
def place_order():
    if 'user' not in session:
        return redirect(url_for('login'))
    conn   = get_db()
    cursor = conn.cursor(cursor_factory=psycopg2.extras.DictCursor)
    if request.method == 'POST':
        customer_id = request.form.get('customer_id')
        item_id     = request.form.get('item_id')
        quantity    = request.form.get('quantity')
        employee_id = request.form.get('employee_id')
        if not all([customer_id, item_id, quantity, employee_id]):
            flash('All fields are required.', 'danger')
        else:
            try:
                cursor.execute("CALL place_order(%s, %s, %s, %s)",
                               (customer_id, employee_id, item_id, quantity))
                conn.commit()
                flash('Order place ho gaya!', 'success')
                return redirect(url_for('orders'))
            except Exception as e:
                conn.rollback()
                flash(f'Error: {str(e)}', 'danger')
    cursor.execute("SELECT customer_id, name, phone FROM customers ORDER BY name")
    customers = cursor.fetchall()
    cursor.execute("SELECT item_id, item_name, price FROM menu_items WHERE is_available = TRUE ORDER BY item_name")
    items = cursor.fetchall()
    cursor.execute("SELECT employee_id, name FROM employees ORDER BY name")
    employees = cursor.fetchall()
    cursor.close(); conn.close()
    return render_template('place_order.html', customers=customers,
                           items=items, employees=employees, user=session['user'])

# ── View Orders ───────────────────────────────────────────────
@app.route('/orders')
def orders():
    if 'user' not in session:
        return redirect(url_for('login'))
    conn   = get_db()
    cursor = conn.cursor(cursor_factory=psycopg2.extras.DictCursor)
    cursor.execute("SELECT * FROM v_order_summary ORDER BY order_date DESC")
    rows = cursor.fetchall()
    cursor.close(); conn.close()
    return render_template('orders.html', orders=rows, user=session['user'])

# ── Delete Order ──────────────────────────────────────────────
# Trigger trg_log_deleted automatically saves to deleted_orders_log
@app.route('/delete_order/<int:order_id>', methods=['POST'])
def delete_order(order_id):
    if 'user' not in session:
        return redirect(url_for('login'))
    try:
        conn = get_db(); cursor = conn.cursor()
        cursor.execute("DELETE FROM orders WHERE order_id = %s", (order_id,))
        conn.commit(); cursor.close(); conn.close()
        flash(f'Order #{order_id} deleted.', 'success')
    except Exception as e:
        flash(f'Error: {str(e)}', 'danger')
    return redirect(url_for('orders'))

# ── Audit Log ─────────────────────────────────────────────────
@app.route('/audit_log')
def audit_log():
    if 'user' not in session:
        return redirect(url_for('login'))
    conn   = get_db()
    cursor = conn.cursor(cursor_factory=psycopg2.extras.DictCursor)
    cursor.execute("SELECT * FROM deleted_orders_log ORDER BY deleted_at DESC")
    logs = cursor.fetchall()
    cursor.close(); conn.close()
    return render_template('audit_log.html', logs=logs, user=session['user'])

if __name__ == '__main__':
    app.run(debug=True)