# Cafe Order Management System — Backend

A RESTful API built with Java JAX-RS (Jersey), PostgreSQL, and Flyway. It handles authentication, menu management, user management, and order management for a cafe environment.

---

## Table of Contents

- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Database](#database)
- [Security](#security)
- [API Reference](#api-reference)
  - [Health](#health)
  - [Auth](#auth)
  - [Users](#users)
  - [Categories](#categories)
  - [Menu Items](#menu-items)
  - [Orders](#orders)
- [Roles and Permissions](#roles-and-permissions)
- [Error Responses](#error-responses)

---

## Tech Stack

| Component        | Technology                          |
|------------------|-------------------------------------|
| Language         | Java 17                             |
| REST Framework   | JAX-RS via Jersey 3.1               |
| HTTP Server      | Grizzly2                            |
| Database         | PostgreSQL                          |
| DB Migrations    | Flyway 10                           |
| Authentication   | JWT (jjwt 0.12)                     |
| Password Hashing | BCrypt (jBCrypt 0.4)                |
| JSON             | Jackson (via Jersey media module)   |
| Build Tool       | Maven                               |

---

## Project Structure

```
backend/cafe-order-backend/
├── src/main/java/com/cafe/
│   ├── Application.java               # Entry point — starts Grizzly server
│   ├── config/
│   │   ├── DatabaseConfig.java        # Loads DB credentials, provides connections
│   │   ├── FlywayConfig.java          # Runs Flyway migrations on startup
│   │   ├── DatabaseTest.java          # Manual DB connection test utility
│   │   └── MigrationRunner.java       # Manual migration runner utility
│   ├── controller/
│   │   ├── HealthController.java      # GET /api/health
│   │   ├── AuthController.java        # POST /api/auth/login, /register, GET /me
│   │   ├── UserController.java        # Full CRUD for /api/users
│   │   ├── CategoryController.java    # Full CRUD for /api/categories
│   │   ├── MenuItemController.java    # Full CRUD for /api/menu-items
│   │   └── OrderController.java       # Full CRUD + status + summary for /api/orders
│   ├── dto/
│   │   ├── LoginRequest.java
│   │   ├── LoginResponse.java
│   │   ├── RegisterRequest.java
│   │   ├── RegisterResponse.java
│   │   ├── UserResponse.java
│   │   ├── UpdateUserRequest.java
│   │   ├── ChangePasswordRequest.java
│   │   ├── CategoryRequest.java
│   │   ├── CategoryResponse.java
│   │   ├── MenuItemRequest.java
│   │   ├── MenuItemResponse.java
│   │   ├── CreateOrderRequest.java
│   │   ├── OrderItemRequest.java
│   │   ├── OrderItemResponse.java
│   │   ├── OrderResponse.java
│   │   ├── UpdateOrderStatusRequest.java
│   │   └── DailySummaryResponse.java
│   ├── model/
│   │   ├── Role.java                  # Role constants and validation
│   │   ├── User.java
│   │   ├── Category.java
│   │   ├── MenuItem.java
│   │   ├── Order.java
│   │   └── OrderItem.java
│   ├── repository/
│   │   ├── UserRepository.java        # Plain JDBC — users table
│   │   ├── CategoryRepository.java    # Plain JDBC — categories table
│   │   ├── MenuItemRepository.java    # Plain JDBC — menu_items table
│   │   └── OrderRepository.java       # Plain JDBC — orders + order_items (transactional)
│   ├── security/
│   │   ├── AuthFilter.java            # ContainerRequestFilter — validates JWT on every request
│   │   └── JwtUtil.java               # Token generation, validation, and claim extraction
│   └── util/
│       ├── ApiResponse.java           # Centralized HTTP response factory
│       └── HashGenerator.java         # BCrypt hash utility
└── src/main/resources/
    ├── application.properties         # DB credentials (git-ignored)
    ├── application.properties.example # Template to copy from
    └── db/migration/
        ├── V1__create_initial_tables.sql   # users, categories, menu_items, orders, order_items
        ├── V2__seed_admin_user.sql          # Default admin account (admin / admin123)
        ├── V3__update_roles.sql             # Split CASHIER_WAITER into CASHIER and WAITER
        └── V4__add_order_daily_number.sql   # Adds daily_order_number column to orders
```

---

## Getting Started

### Prerequisites

- Java 17+
- Maven 3.8+
- PostgreSQL running locally

### Setup

1. Create the database:
   ```sql
   CREATE DATABASE cafe_order_db;
   ```

2. Copy the properties template and fill in your credentials:
   ```bash
   cp src/main/resources/application.properties.example src/main/resources/application.properties
   ```

   ```properties
   db.url=jdbc:postgresql://localhost:5432/cafe_order_db
   db.username=your_db_username
   db.password=your_db_password
   ```

3. Run the application:
   ```bash
   mvn compile exec:java -Dexec.mainClass="com.cafe.Application"
   ```

   On startup, Flyway automatically runs all pending migrations and creates the tables.

4. The API is available at:
   ```
   http://localhost:8080/api/
   ```

### Default Admin Account

Seeded by `V2__seed_admin_user.sql`:

| Field    | Value     |
|----------|-----------|
| Username | `admin`   |
| Password | `admin123`|
| Role     | `ADMIN`   |

Change this password immediately in a production environment.

---

## Database

### Schema Overview

```
users
  id, full_name, username, password_hash, role, is_active, created_at

categories
  id, name, description, is_active, created_at

menu_items
  id, category_id (FK→categories), name, description, price, is_available, created_at

orders
  id, user_id (FK→users), status, daily_order_number, created_at

order_items
  id, order_id (FK→orders CASCADE), menu_item_id (FK→menu_items RESTRICT),
  quantity, unit_price
```

### Key design decisions

- `order_items.unit_price` is a **price snapshot** — it records the menu item price at the time the order was placed. If the menu price changes later, existing orders are unaffected.
- `orders.daily_order_number` resets to 1 each day. It is computed at insert time by counting today's orders. The internal `id` remains for FK integrity; `dailyOrderNumber` is what gets displayed to users.
- `order_items` has a `UNIQUE (order_id, menu_item_id)` constraint — the same menu item cannot appear twice in one order.
- `menu_items → categories` and `order_items → menu_items` use `ON DELETE RESTRICT` — you must remove or reassign child records before deleting a parent.
- `order_items → orders` uses `ON DELETE CASCADE` — cancelling an order removes its items automatically.

---

## Security

- Every request except `POST /api/auth/login` and `GET /api/health` requires a valid JWT in the `Authorization: Bearer <token>` header.
- The `AuthFilter` validates the token and injects `userId`, `username`, and `role` as request properties, which controllers read with `ctx.getProperty(...)`.
- Tokens expire after **24 hours**.
- Passwords are hashed with BCrypt before storage and never returned in any response.

---

## API Reference

Base path: `http://localhost:8080/api`

All request and response bodies are JSON. All endpoints except login and health require `Authorization: Bearer <token>`.

---

### Health

#### `GET /api/health`
No authentication required.

**Response `200`**
```json
{ "status": "UP", "message": "Cafe API is running" }
```

---

### Auth

#### `POST /api/auth/login`
Authenticate and receive a JWT. No token required.

**Request**
```json
{
  "username": "admin",
  "password": "admin123"
}
```

**Response `200`**
```json
{
  "token": "<jwt>",
  "userId": 1,
  "username": "admin",
  "fullName": "System Administrator",
  "role": "ADMIN"
}
```

---

#### `GET /api/auth/me`
Returns the current authenticated user's profile.

**Response `200`**
```json
{
  "id": 1,
  "fullName": "System Administrator",
  "username": "admin",
  "role": "ADMIN",
  "active": true,
  "createdAt": "2026-12-16T12:00:00Z"
}
```

---

#### `POST /api/auth/register`
Register a new staff account. **ADMIN only.**

**Request**
```json
{
  "fullName": "Sara Tesfaye",
  "username": "sara",
  "password": "pass123",
  "role": "CASHIER"
}
```

**Response `201`**
```json
{
  "id": 2,
  "fullName": "Sara Tesfaye",
  "username": "sara",
  "role": "CASHIER",
  "active": true
}
```

---

### Users

#### `GET /api/users`
List all staff accounts. Optional filter: `?role=CASHIER`. **ADMIN only.**

**Response `200`** — array of user objects.

---

#### `GET /api/users/{id}`
Get one staff account. **ADMIN only.**

**Response `200`**
```json
{
  "id": 2,
  "fullName": "Sara Tesfaye",
  "username": "sara",
  "role": "CASHIER",
  "active": true,
  "createdAt": "2026-12-16T12:00:00Z"
}
```

---

#### `POST /api/users`
Create a staff account. **ADMIN only.**

Same request/response shape as `POST /api/auth/register`. Prefer this endpoint for user management; `/auth/register` exists for backward compatibility.

---

#### `PUT /api/users/{id}`
Update a staff account's name, username, role, and active status. **ADMIN only.**

**Request**
```json
{
  "fullName": "Sara T. Updated",
  "username": "sara",
  "role": "WAITER",
  "active": true
}
```

**Response `200`** — updated user object.

**Rules:**
- An admin cannot deactivate their own account.
- An admin cannot change their own role.

---

#### `PUT /api/users/{id}/password`
Reset a staff member's password. **ADMIN only.**

**Request**
```json
{ "newPassword": "newpass456" }
```

**Response `200`**
```json
{ "message": "Password updated successfully" }
```

---

#### `DELETE /api/users/{id}`
Delete a staff account. **ADMIN only.**

- Returns `400` if the admin tries to delete their own account.
- Returns `409` if the user has existing orders on record (FK RESTRICT).

**Response `204`** — no body.

---

### Categories

#### `GET /api/categories`
- **ADMIN** — returns all categories including inactive ones.
- **CASHIER, WAITER, WORKER** — returns active categories only.

**Response `200`**
```json
[
  {
    "id": 1,
    "name": "Coffee",
    "description": "Hot and cold coffee drinks",
    "active": true,
    "createdAt": "2026-12-16T12:00:00Z"
  }
]
```

---

#### `GET /api/categories/{id}`
Get one category. All authenticated roles.

---

#### `POST /api/categories`
Create a category. **ADMIN only.**

**Request**
```json
{ "name": "Coffee", "description": "Hot and cold coffee drinks" }
```

**Response `201`** — created category object.

---

#### `PUT /api/categories/{id}`
Update a category. **ADMIN only.**

**Request**
```json
{ "name": "Coffee", "description": "Updated description" }
```

**Response `200`** — updated category object.

---

#### `DELETE /api/categories/{id}`
Delete a category. **ADMIN only.**

- Returns `409` if the category still has menu items (FK RESTRICT). Delete or move the items first.

**Response `204`** — no body.

---

### Menu Items

#### `GET /api/menu-items`
Optional query params:
- `?available=true` — available items only (ADMIN only filter)
- `?categoryId=1` — filter by category
- `?search=latte` — partial, case-insensitive name search

- **ADMIN** — sees all items by default; can pass `?available=true` to filter.
- **CASHIER, WAITER, WORKER** — always see available items in active categories only.

**Response `200`**
```json
[
  {
    "id": 1,
    "categoryId": 1,
    "categoryName": "Coffee",
    "name": "Latte",
    "description": "Espresso with steamed milk",
    "price": 85.00,
    "available": true,
    "createdAt": "2026-12-16T12:00:00Z"
  }
]
```

---

#### `GET /api/menu-items/{id}`
Get one menu item. All authenticated roles.

---

#### `POST /api/menu-items`
Add a menu item. **ADMIN only.**

**Request**
```json
{
  "categoryId": 1,
  "name": "Latte",
  "description": "Espresso with steamed milk",
  "price": 85.00,
  "available": true
}
```

**Response `201`** — created menu item object.

---

#### `PUT /api/menu-items/{id}`
Update a menu item. **ADMIN only.**

Same request shape as POST. **Response `200`** — updated menu item object.

---

#### `DELETE /api/menu-items/{id}`
Delete a menu item. **ADMIN only.**

- Returns `409` if the item is part of existing orders (FK RESTRICT).

**Response `204`** — no body.

---

### Orders

#### `GET /api/orders/summary`
Daily summary for today.

- **CASHIER, WAITER** — their own orders only.
- **ADMIN** — whole cafe.

**Response `200`**
```json
{
  "date": "2026-12-16",
  "completedOrders": 12,
  "totalSales": 1540.50
}
```

---

#### `GET /api/orders`
List orders. Optional filter: `?status=PENDING`.

- **ADMIN, WORKER** — all orders.
- **CASHIER, WAITER** — their own orders only.

**Response `200`** — array of order objects (see below).

---

#### `GET /api/orders/{id}`
Get full order details including all items.

- **ADMIN, WORKER** — any order.
- **CASHIER, WAITER** — their own orders only.

**Response `200`**
```json
{
  "id": 5,
  "dailyOrderNumber": 3,
  "createdByUsername": "sara",
  "createdByFullName": "Sara Tesfaye",
  "status": "PENDING",
  "createdAt": "2026-12-16T09:15:00Z",
  "items": [
    {
      "menuItemId": 1,
      "menuItemName": "Latte",
      "quantity": 2,
      "unitPrice": 85.00,
      "subtotal": 170.00
    }
  ],
  "totalPrice": 170.00
}
```

---

#### `POST /api/orders`
Create a new order. **CASHIER, WAITER only.**

**Request**
```json
{
  "items": [
    { "menuItemId": 1, "quantity": 2 },
    { "menuItemId": 3, "quantity": 1 }
  ]
}
```

**Response `201`** — full order object.

**Rules:**
- Must contain at least one item.
- Each menu item must exist and be available.
- Duplicate `menuItemId` entries are rejected — combine quantities instead.
- Unit prices are snapshotted from the menu at the time of creation.
- `dailyOrderNumber` starts at 1 each day and increments with every new order.

---

#### `PUT /api/orders/{id}`
Edit an order's items. **CASHIER, WAITER only — own orders, PENDING status only.**

Same request shape as POST. Replaces all existing items with the new list and re-snapshots prices.

**Response `200`** — updated order object.

---

#### `PUT /api/orders/{id}/status`
Update order status. **WORKER only.**

**Request**
```json
{ "status": "PREPARING" }
```

**Response `200`** — updated order object.

**Status flow — must follow this sequence, no skipping or reversing:**
```
PENDING → PREPARING → COMPLETED
```

---

#### `DELETE /api/orders/{id}`
Cancel an order. **CASHIER, WAITER only — own orders, PENDING status only.**

**Response `204`** — no body.

---

## Roles and Permissions

| Endpoint                        | ADMIN | CASHIER | WAITER | WORKER |
|---------------------------------|-------|---------|--------|--------|
| `POST /auth/login`              | ✅    | ✅      | ✅     | ✅     |
| `GET /auth/me`                  | ✅    | ✅      | ✅     | ✅     |
| `POST /auth/register`           | ✅    | ❌      | ❌     | ❌     |
| `GET /users`                    | ✅    | ❌      | ❌     | ❌     |
| `POST /users`                   | ✅    | ❌      | ❌     | ❌     |
| `PUT /users/{id}`               | ✅    | ❌      | ❌     | ❌     |
| `PUT /users/{id}/password`      | ✅    | ❌      | ❌     | ❌     |
| `DELETE /users/{id}`            | ✅    | ❌      | ❌     | ❌     |
| `GET /categories`               | ✅    | ✅      | ✅     | ✅     |
| `POST /categories`              | ✅    | ❌      | ❌     | ❌     |
| `PUT /categories/{id}`          | ✅    | ❌      | ❌     | ❌     |
| `DELETE /categories/{id}`       | ✅    | ❌      | ❌     | ❌     |
| `GET /menu-items`               | ✅    | ✅      | ✅     | ✅     |
| `POST /menu-items`              | ✅    | ❌      | ❌     | ❌     |
| `PUT /menu-items/{id}`          | ✅    | ❌      | ❌     | ❌     |
| `DELETE /menu-items/{id}`       | ✅    | ❌      | ❌     | ❌     |
| `GET /orders`                   | ✅    | own     | own    | ✅     |
| `GET /orders/summary`           | ✅    | own     | own    | ❌     |
| `POST /orders`                  | ❌    | ✅      | ✅     | ❌     |
| `PUT /orders/{id}`              | ❌    | own     | own    | ❌     |
| `PUT /orders/{id}/status`       | ❌    | ❌      | ❌     | ✅     |
| `DELETE /orders/{id}`           | ❌    | own     | own    | ❌     |

---

## Error Responses

All errors return a JSON body in this shape:

```json
{ "error": "Descriptive message here" }
```

| Status | Meaning                                      |
|--------|----------------------------------------------|
| `400`  | Bad request — missing or invalid input       |
| `401`  | Unauthorized — missing, invalid, or expired token |
| `403`  | Forbidden — authenticated but wrong role     |
| `404`  | Not found — resource does not exist          |
| `409`  | Conflict — duplicate name, FK constraint     |
| `500`  | Internal server error                        |
