# Restaurant Management System

Full-stack restaurant management system built with PostgreSQL and Flask. Supports role-based access for Manager, Cashier, and Chef to manage menu items, orders, customers, and payments.

## Features
- Role-based login (Manager, Cashier, Chef)
- Menu management — view by category, add new items
- Order placement via stored procedures
- Order history with delete + audit logging
- Auto-calculated order totals via database triggers
- Revenue reporting via materialized views

## Database Highlights
- Normalized schema (1NF–3NF), 6 tables with proper relations
- Triggers: auto-total calculation, price validation, deleted-order audit log
- Stored procedures: place_order, update_menu_price, calculate_bill
- View and materialized view for order/revenue reporting
- Role-based database access control (manager, cashier, chef)

## Tech Stack
Python, Flask, PostgreSQL, psycopg2, HTML/CSS

## Setup
1. Create database: `createdb restaurant_system`
2. Run schema: `psql -d restaurant_system -f restaurant_system.sql`
3. Install dependencies: `pip install flask psycopg2`
4. Update DB credentials in `app.py`
5. Run: `python app.py`

Demo login: manager / manager123

## Author
Malaika Fatima — group project, database administration coursework
