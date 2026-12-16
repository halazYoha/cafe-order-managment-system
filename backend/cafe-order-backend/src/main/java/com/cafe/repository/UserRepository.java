package com.cafe.repository;

import com.cafe.config.DatabaseConfig;
import com.cafe.model.User;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

public class UserRepository {

    private static final String SELECT_BASE =
            "SELECT id, full_name, username, password_hash, role, is_active, created_at " +
            "FROM users ";

    // -------------------------------------------------------
    // Queries
    // -------------------------------------------------------

    // Find a user by username — used during login
    public Optional<User> findByUsername(String username) throws SQLException {
        String sql = SELECT_BASE + "WHERE username = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, username);
            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) return Optional.of(mapRow(rs));
                return Optional.empty();
            }
        }
    }

    // Find a user by ID
    public Optional<User> findById(long id) throws SQLException {
        String sql = SELECT_BASE + "WHERE id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, id);
            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) return Optional.of(mapRow(rs));
                return Optional.empty();
            }
        }
    }

    // List all users, optionally filtered by role
    public List<User> findAll(String roleFilter) throws SQLException {
        String sql = roleFilter != null
                ? SELECT_BASE + "WHERE role = ? ORDER BY full_name ASC"
                : SELECT_BASE + "ORDER BY full_name ASC";

        List<User> list = new ArrayList<>();
        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            if (roleFilter != null) stmt.setString(1, roleFilter);
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) list.add(mapRow(rs));
            }
        }
        return list;
    }

    // Check if a username is already taken
    public boolean existsByUsername(String username) throws SQLException {
        String sql = "SELECT 1 FROM users WHERE username = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, username);
            try (ResultSet rs = stmt.executeQuery()) {
                return rs.next();
            }
        }
    }

    // Check if a username is taken by a different user (for updates)
    public boolean existsByUsernameAndNotId(String username, long excludeId) throws SQLException {
        String sql = "SELECT 1 FROM users WHERE username = ? AND id <> ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, username);
            stmt.setLong(2, excludeId);
            try (ResultSet rs = stmt.executeQuery()) {
                return rs.next();
            }
        }
    }

    // -------------------------------------------------------
    // Mutations
    // -------------------------------------------------------

    // Insert a new user and return the full saved record
    public User save(String fullName, String username,
                     String passwordHash, String role) throws SQLException {

        String sql = "INSERT INTO users (full_name, username, password_hash, role) " +
                     "VALUES (?, ?, ?, ?) RETURNING id";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, fullName);
            stmt.setString(2, username);
            stmt.setString(3, passwordHash);
            stmt.setString(4, role);

            try (ResultSet rs = stmt.executeQuery()) {
                rs.next();
                long newId = rs.getLong("id");
                return findById(newId).orElseThrow();
            }
        }
    }

    // Update full name, username, role, and active flag
    public Optional<User> update(long id, String fullName,
                                 String username, String role,
                                 boolean active) throws SQLException {

        String sql = "UPDATE users SET full_name = ?, username = ?, role = ?, is_active = ? " +
                     "WHERE id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, fullName);
            stmt.setString(2, username);
            stmt.setString(3, role);
            stmt.setBoolean(4, active);
            stmt.setLong(5, id);

            int rows = stmt.executeUpdate();
            if (rows == 0) return Optional.empty();
            return findById(id);
        }
    }

    // Update only the password hash
    public boolean updatePassword(long id, String passwordHash) throws SQLException {
        String sql = "UPDATE users SET password_hash = ? WHERE id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, passwordHash);
            stmt.setLong(2, id);
            return stmt.executeUpdate() > 0;
        }
    }

    // Delete a user — will fail if the user has orders (FK RESTRICT)
    public boolean delete(long id) throws SQLException {
        String sql = "DELETE FROM users WHERE id = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setLong(1, id);
            return stmt.executeUpdate() > 0;
        }
    }

    // -------------------------------------------------------
    // Mapping
    // -------------------------------------------------------
    private User mapRow(ResultSet rs) throws SQLException {
        User user = new User();
        user.setId(rs.getLong("id"));
        user.setFullName(rs.getString("full_name"));
        user.setUsername(rs.getString("username"));
        user.setPasswordHash(rs.getString("password_hash"));
        user.setRole(rs.getString("role"));
        user.setActive(rs.getBoolean("is_active"));
        user.setCreatedAt(rs.getObject("created_at", java.time.OffsetDateTime.class));
        return user;
    }
}
