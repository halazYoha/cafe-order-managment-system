package com.cafe.repository;

import com.cafe.config.DatabaseConfig;
import com.cafe.model.User;

import java.sql.*;
import java.util.Optional;

public class UserRepository {

    // Find a user by username — used during login
    public Optional<User> findByUsername(String username) throws SQLException {

        String sql = "SELECT id, full_name, username, password_hash, role, " +
                     "is_active, created_at FROM users WHERE username = ?";

        try (Connection conn = DatabaseConfig.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {

            stmt.setString(1, username);

            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) {
                    return Optional.of(mapRow(rs));
                }
                return Optional.empty();
            }
        }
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

    // Insert a new user and return the generated ID
    public long save(String fullName, String username,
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
                return rs.getLong("id");
            }
        }
    }

    // Map a ResultSet row to a User object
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
