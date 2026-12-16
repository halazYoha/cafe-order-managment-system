package com.cafe.repository;

import com.cafe.config.DatabaseConfig;
import com.cafe.model.Category;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

public class CategoryRepository {

    // Get all categories
    public List<Category> findAll() throws SQLException {
        String sql = "SELECT id, name, description, is_active, created_at " +
                     "FROM categories ORDER BY name ASC";

        List<Category> list = new ArrayList<>();
        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {

            while (rs.next()) {
                list.add(mapRow(rs));
            }
        }
        return list;
    }

    // Get only active categories (used by cashier/waiter when creating orders)
    public List<Category> findAllActive() throws SQLException {
        String sql = "SELECT id, name, description, is_active, created_at " +
                     "FROM categories WHERE is_active = TRUE ORDER BY name ASC";

        List<Category> list = new ArrayList<>();
        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {

            while (rs.next()) {
                list.add(mapRow(rs));
            }
        }
        return list;
    }

    // Find by ID
    public Optional<Category> findById(long id) throws SQLException {
        String sql = "SELECT id, name, description, is_active, created_at " +
                     "FROM categories WHERE id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, id);

            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) return Optional.of(mapRow(rs));
                return Optional.empty();
            }
        }
    }

    // Check if a category name already exists (case-insensitive)
    public boolean existsByName(String name) throws SQLException {
        String sql = "SELECT 1 FROM categories WHERE LOWER(name) = LOWER(?)";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, name);
            try (ResultSet rs = stmt.executeQuery()) {
                return rs.next();
            }
        }
    }

    // Check if a name exists but belongs to a different category (for updates)
    public boolean existsByNameAndNotId(String name, long excludeId) throws SQLException {
        String sql = "SELECT 1 FROM categories WHERE LOWER(name) = LOWER(?) AND id <> ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, name);
            stmt.setLong(2, excludeId);
            try (ResultSet rs = stmt.executeQuery()) {
                return rs.next();
            }
        }
    }

    // Insert a new category
    public Category save(String name, String description) throws SQLException {
        String sql = "INSERT INTO categories (name, description) " +
                     "VALUES (?, ?) RETURNING id, name, description, is_active, created_at";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, name.trim());
            stmt.setString(2, description != null ? description.trim() : null);

            try (ResultSet rs = stmt.executeQuery()) {
                rs.next();
                return mapRow(rs);
            }
        }
    }

    // Update a category
    public Optional<Category> update(long id, String name,
                                     String description, boolean active) throws SQLException {
        String sql = "UPDATE categories SET name = ?, description = ?, is_active = ? " +
                     "WHERE id = ? " +
                     "RETURNING id, name, description, is_active, created_at";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, name.trim());
            stmt.setString(2, description != null ? description.trim() : null);
            stmt.setBoolean(3, active);
            stmt.setLong(4, id);

            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) return Optional.of(mapRow(rs));
                return Optional.empty();
            }
        }
    }

    // Delete a category — will fail if menu items reference it (FK RESTRICT)
    public boolean delete(long id) throws SQLException {
        String sql = "DELETE FROM categories WHERE id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, id);
            return stmt.executeUpdate() > 0;
        }
    }

    private Category mapRow(ResultSet rs) throws SQLException {
        Category c = new Category();
        c.setId(rs.getLong("id"));
        c.setName(rs.getString("name"));
        c.setDescription(rs.getString("description"));
        c.setActive(rs.getBoolean("is_active"));
        c.setCreatedAt(rs.getObject("created_at", java.time.OffsetDateTime.class));
        return c;
    }
}
