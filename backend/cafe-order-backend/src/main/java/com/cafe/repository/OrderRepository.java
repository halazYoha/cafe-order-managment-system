package com.cafe.repository;

import com.cafe.config.DatabaseConfig;
import com.cafe.model.Order;
import com.cafe.model.OrderItem;

import java.math.BigDecimal;
import java.sql.*;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

public class OrderRepository {

    // -------------------------------------------------------
    // Base SELECT — joins users so we get creator info
    // -------------------------------------------------------
    private static final String SELECT_ORDER =
            "SELECT o.id, o.daily_order_number, o.user_id, o.status, o.created_at, " +
            "       u.username AS created_by_username, u.full_name AS created_by_full_name " +
            "FROM orders o " +
            "JOIN users u ON u.id = o.user_id ";

    private static final String SELECT_ITEMS =
            "SELECT oi.id, oi.order_id, oi.menu_item_id, oi.quantity, oi.unit_price, " +
            "       m.name AS menu_item_name " +
            "FROM order_items oi " +
            "JOIN menu_items m ON m.id = oi.menu_item_id ";

    // -------------------------------------------------------
    // Queries
    // -------------------------------------------------------

    public Optional<Order> findById(long id) throws SQLException {
        String sql = SELECT_ORDER + "WHERE o.id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, id);
            try (ResultSet rs = stmt.executeQuery()) {
                if (!rs.next()) return Optional.empty();
                Order order = mapOrderRow(rs);
                order.setItems(findItemsByOrderId(conn, id));
                return Optional.of(order);
            }
        }
    }

    // List orders — optional filters: status, userId (null = no filter)
    public List<Order> findAll(String statusFilter, Long userIdFilter) throws SQLException {
        StringBuilder sql = new StringBuilder(SELECT_ORDER + "WHERE 1=1 ");
        List<Object> params = new ArrayList<>();

        if (statusFilter != null) {
            sql.append("AND o.status = ? ");
            params.add(statusFilter);
        }
        if (userIdFilter != null) {
            sql.append("AND o.user_id = ? ");
            params.add(userIdFilter);
        }
        sql.append("ORDER BY o.created_at DESC");

        List<Order> orders = new ArrayList<>();
        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql.toString())) {

            for (int i = 0; i < params.size(); i++) {
                stmt.setObject(i + 1, params.get(i));
            }

            try (ResultSet rs = stmt.executeQuery()) {
                // Collect orders first, then batch-load items
                Map<Long, Order> orderMap = new LinkedHashMap<>();
                while (rs.next()) {
                    Order o = mapOrderRow(rs);
                    orderMap.put(o.getId(), o);
                }

                // Load items for all orders in one query
                if (!orderMap.isEmpty()) {
                    loadItemsForOrders(conn, orderMap);
                }

                orders.addAll(orderMap.values());
            }
        }
        return orders;
    }

    // -------------------------------------------------------
    // Daily summary — completed orders count and total sales
    // userIdFilter null = whole cafe (admin view)
    // -------------------------------------------------------
    public DailySummary getDailySummary(Long userIdFilter) throws SQLException {
        StringBuilder sql = new StringBuilder(
                "SELECT COUNT(DISTINCT o.id) AS completed_orders, " +
                "       COALESCE(SUM(oi.unit_price * oi.quantity), 0) AS total_sales " +
                "FROM orders o " +
                "JOIN order_items oi ON oi.order_id = o.id " +
                "WHERE o.status = 'COMPLETED' " +
                "AND DATE(o.created_at AT TIME ZONE 'UTC') = CURRENT_DATE ");

        if (userIdFilter != null) {
            sql.append("AND o.user_id = ?");
        }

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql.toString())) {

            if (userIdFilter != null) stmt.setLong(1, userIdFilter);

            try (ResultSet rs = stmt.executeQuery()) {
                rs.next();
                int count          = rs.getInt("completed_orders");
                BigDecimal sales   = rs.getBigDecimal("total_sales");
                return new DailySummary(count, sales != null ? sales : BigDecimal.ZERO);
            }
        }
    }

    // -------------------------------------------------------
    // Mutations
    // -------------------------------------------------------

    // Create order + items atomically in one transaction
    public Order save(long userId,
                      List<long[]> itemLines) throws SQLException {
        // itemLines: each long[] is { menuItemId, quantity }
        // unit prices are fetched inside the transaction

        Connection conn = DatabaseConfig.getConnection();
        conn.setAutoCommit(false);
        try {
            // 1. Compute today's daily order number
            int dailyNumber = nextDailyOrderNumber(conn);

            // 2. Insert the order
            long orderId;
            String insertOrder =
                    "INSERT INTO orders (user_id, status, daily_order_number) " +
                    "VALUES (?, 'PENDING', ?) RETURNING id";

            try (PreparedStatement stmt = conn.prepareStatement(insertOrder)) {
                stmt.setLong(1, userId);
                stmt.setInt(2, dailyNumber);
                try (ResultSet rs = stmt.executeQuery()) {
                    rs.next();
                    orderId = rs.getLong("id");
                }
            }

            // 3. Insert each order item — snapshot the current price
            String insertItem =
                    "INSERT INTO order_items (order_id, menu_item_id, quantity, unit_price) " +
                    "SELECT ?, ?, ?, price FROM menu_items WHERE id = ?";

            try (PreparedStatement stmt = conn.prepareStatement(insertItem)) {
                for (long[] line : itemLines) {
                    long menuItemId = line[0];
                    int  quantity   = (int) line[1];
                    stmt.setLong(1, orderId);
                    stmt.setLong(2, menuItemId);
                    stmt.setInt(3, quantity);
                    stmt.setLong(4, menuItemId);
                    stmt.addBatch();
                }
                stmt.executeBatch();
            }

            conn.commit();

            // 4. Return the full saved order
            return findByIdWithConnection(conn, orderId);

        } catch (SQLException e) {
            conn.rollback();
            throw e;
        } finally {
            conn.setAutoCommit(true);
            conn.close();
        }
    }

    // Update order items — replace all items atomically (PENDING orders only)
    public Order updateItems(long orderId,
                             List<long[]> itemLines) throws SQLException {

        Connection conn = DatabaseConfig.getConnection();
        conn.setAutoCommit(false);
        try {
            // 1. Delete existing items
            try (PreparedStatement stmt = conn.prepareStatement(
                    "DELETE FROM order_items WHERE order_id = ?")) {
                stmt.setLong(1, orderId);
                stmt.executeUpdate();
            }

            // 2. Insert new items — re-snapshot prices
            String insertItem =
                    "INSERT INTO order_items (order_id, menu_item_id, quantity, unit_price) " +
                    "SELECT ?, ?, ?, price FROM menu_items WHERE id = ?";

            try (PreparedStatement stmt = conn.prepareStatement(insertItem)) {
                for (long[] line : itemLines) {
                    long menuItemId = line[0];
                    int  quantity   = (int) line[1];
                    stmt.setLong(1, orderId);
                    stmt.setLong(2, menuItemId);
                    stmt.setInt(3, quantity);
                    stmt.setLong(4, menuItemId);
                    stmt.addBatch();
                }
                stmt.executeBatch();
            }

            conn.commit();
            return findByIdWithConnection(conn, orderId);

        } catch (SQLException e) {
            conn.rollback();
            throw e;
        } finally {
            conn.setAutoCommit(true);
            conn.close();
        }
    }

    // Update order status
    public Optional<Order> updateStatus(long orderId, String newStatus) throws SQLException {
        String sql = "UPDATE orders SET status = ? WHERE id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, newStatus);
            stmt.setLong(2, orderId);
            int rows = stmt.executeUpdate();
            if (rows == 0) return Optional.empty();
            return findById(orderId);
        }
    }

    // Delete order — cascade removes order_items via FK
    public boolean delete(long orderId) throws SQLException {
        String sql = "DELETE FROM orders WHERE id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, orderId);
            return stmt.executeUpdate() > 0;
        }
    }

    // -------------------------------------------------------
    // Internal helpers
    // -------------------------------------------------------

    // Compute the next daily_order_number for today
    private int nextDailyOrderNumber(Connection conn) throws SQLException {
        String sql = "SELECT COUNT(*) + 1 FROM orders " +
                     "WHERE DATE(created_at AT TIME ZONE 'UTC') = CURRENT_DATE";

        try (PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {
            rs.next();
            return rs.getInt(1);
        }
    }

    // Fetch a full order using an already-open connection (used inside transactions)
    private Order findByIdWithConnection(Connection conn, long id) throws SQLException {
        String sql = SELECT_ORDER + "WHERE o.id = ?";

        try (PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setLong(1, id);
            try (ResultSet rs = stmt.executeQuery()) {
                if (!rs.next()) throw new SQLException("Order not found after save: " + id);
                Order order = mapOrderRow(rs);
                order.setItems(findItemsByOrderId(conn, id));
                return order;
            }
        }
    }

    private List<OrderItem> findItemsByOrderId(Connection conn, long orderId) throws SQLException {
        String sql = SELECT_ITEMS + "WHERE oi.order_id = ? ORDER BY oi.id ASC";

        List<OrderItem> items = new ArrayList<>();
        try (PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setLong(1, orderId);
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) items.add(mapItemRow(rs));
            }
        }
        return items;
    }

    // Batch-load items for a list of orders to avoid N+1 queries
    private void loadItemsForOrders(Connection conn,
                                    Map<Long, Order> orderMap) throws SQLException {

        // Build  WHERE oi.order_id IN (?,?,?)
        StringBuilder inClause = new StringBuilder(SELECT_ITEMS + "WHERE oi.order_id IN (");
        List<Long> ids = new ArrayList<>(orderMap.keySet());
        for (int i = 0; i < ids.size(); i++) {
            inClause.append(i == 0 ? "?" : ",?");
        }
        inClause.append(") ORDER BY oi.order_id ASC, oi.id ASC");

        try (PreparedStatement stmt = conn.prepareStatement(inClause.toString())) {
            for (int i = 0; i < ids.size(); i++) {
                stmt.setLong(i + 1, ids.get(i));
            }
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    OrderItem item = mapItemRow(rs);
                    Order order = orderMap.get(item.getOrderId());
                    if (order != null) order.getItems().add(item);
                }
            }
        }
    }

    private Order mapOrderRow(ResultSet rs) throws SQLException {
        Order o = new Order();
        o.setId(rs.getLong("id"));
        o.setDailyOrderNumber(rs.getInt("daily_order_number"));
        o.setUserId(rs.getLong("user_id"));
        o.setCreatedByUsername(rs.getString("created_by_username"));
        o.setCreatedByFullName(rs.getString("created_by_full_name"));
        o.setStatus(rs.getString("status"));
        o.setCreatedAt(rs.getObject("created_at", java.time.OffsetDateTime.class));
        return o;
    }

    private OrderItem mapItemRow(ResultSet rs) throws SQLException {
        OrderItem i = new OrderItem();
        i.setId(rs.getLong("id"));
        i.setOrderId(rs.getLong("order_id"));
        i.setMenuItemId(rs.getLong("menu_item_id"));
        i.setMenuItemName(rs.getString("menu_item_name"));
        i.setQuantity(rs.getInt("quantity"));
        i.setUnitPrice(rs.getBigDecimal("unit_price"));
        return i;
    }

    // -------------------------------------------------------
    // Inner value object for daily summary query result
    // -------------------------------------------------------
    public static class DailySummary {
        public final int        completedOrders;
        public final BigDecimal totalSales;

        public DailySummary(int completedOrders, BigDecimal totalSales) {
            this.completedOrders = completedOrders;
            this.totalSales      = totalSales;
        }
    }
}
