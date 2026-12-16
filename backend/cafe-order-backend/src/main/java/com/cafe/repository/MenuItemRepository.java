package com.cafe.repository;

import com.cafe.config.DatabaseConfig;
import com.cafe.model.MenuItem;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

public class MenuItemRepository {

    private static final String SELECT_BASE =
            "SELECT m.id, m.category_id, c.name AS category_name, " +
            "m.name, m.description, m.price, m.is_available, m.created_at " +
            "FROM menu_items m " +
            "JOIN categories c ON c.id = m.category_id ";

    // Get all menu items
    public List<MenuItem> findAll() throws SQLException {
        String sql = SELECT_BASE + "ORDER BY c.name ASC, m.name ASC";

        List<MenuItem> list = new ArrayList<>();
        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {

            while (rs.next()) list.add(mapRow(rs));
        }
        return list;
    }

    // Get only available items (used by cashier/waiter when placing orders)
    public List<MenuItem> findAllAvailable() throws SQLException {
        String sql = SELECT_BASE +
                     "WHERE m.is_available = TRUE AND c.is_active = TRUE " +
                     "ORDER BY c.name ASC, m.name ASC";

        List<MenuItem> list = new ArrayList<>();
        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {

            while (rs.next()) list.add(mapRow(rs));
        }
        return list;
    }

    // Get items by category
    public List<MenuItem> findByCategoryId(long categoryId) throws SQLException {
        String sql = SELECT_BASE + "WHERE m.category_id = ? ORDER BY m.name ASC";

        List<MenuItem> list = new ArrayList<>();
        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, categoryId);
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) list.add(mapRow(rs));
            }
        }
        return list;
    }

    // Search by name (partial, case-insensitive)
    public List<MenuItem> search(String keyword) throws SQLException {
        String sql = SELECT_BASE +
                     "WHERE LOWER(m.name) LIKE LOWER(?) " +
                     "ORDER BY m.name ASC";

        List<MenuItem> list = new ArrayList<>();
        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, "%" + keyword.trim() + "%");
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) list.add(mapRow(rs));
            }
        }
        return list;
    }

    // Find by ID
    public Optional<MenuItem> findById(long id) throws SQLException {
        String sql = SELECT_BASE + "WHERE m.id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, id);
            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) return Optional.of(mapRow(rs));
                return Optional.empty();
            }
        }
    }

    // Insert a new menu item
    public MenuItem save(long categoryId, String name, String description,
                         java.math.BigDecimal price, boolean available) throws SQLException {

        String sql = "INSERT INTO menu_items (category_id, name, description, price, is_available) " +
                     "VALUES (?, ?, ?, ?, ?) RETURNING id, category_id, name, description, " +
                     "price, is_available, created_at";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, categoryId);
            stmt.setString(2, name.trim());
            stmt.setString(3, description != null ? description.trim() : null);
            stmt.setBigDecimal(4, price);
            stmt.setBoolean(5, available);

            try (ResultSet rs = stmt.executeQuery()) {
                rs.next();
                // category_name not returned by INSERT — fetch the full record
                long newId = rs.getLong("id");
                return findById(newId).orElseThrow();
            }
        }
    }

    // Update a menu item
    public Optional<MenuItem> update(long id, long categoryId, String name,
                                     String description, java.math.BigDecimal price,
                                     boolean available) throws SQLException {

        String sql = "UPDATE menu_items SET category_id = ?, name = ?, description = ?, " +
                     "price = ?, is_available = ? WHERE id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, categoryId);
            stmt.setString(2, name.trim());
            stmt.setString(3, description != null ? description.trim() : null);
            stmt.setBigDecimal(4, price);
            stmt.setBoolean(5, available);
            stmt.setLong(6, id);

            int rows = stmt.executeUpdate();
            if (rows == 0) return Optional.empty();
            return findById(id);
        }
    }

    // Delete a menu item
    public boolean delete(long id) throws SQLException {
        String sql = "DELETE FROM menu_items WHERE id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, id);
            return stmt.executeUpdate() > 0;
        }
    }

    private MenuItem mapRow(ResultSet rs) throws SQLException {
        MenuItem m = new MenuItem();
        m.setId(rs.getLong("id"));
        m.setCategoryId(rs.getLong("category_id"));
        m.setCategoryName(rs.getString("category_name"));
        m.setName(rs.getString("name"));
        m.setDescription(rs.getString("description"));
        m.setPrice(rs.getBigDecimal("price"));
        m.setAvailable(rs.getBoolean("is_available"));
        m.setCreatedAt(rs.getObject("created_at", java.time.OffsetDateTime.class));
        return m;
    }
}
