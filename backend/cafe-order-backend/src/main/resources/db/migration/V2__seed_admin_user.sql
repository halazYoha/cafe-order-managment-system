-- ==========================================
-- V2: Seed initial admin user
-- Username : admin
-- Password : admin123  (BCrypt hashed)
-- ==========================================

INSERT INTO users (full_name, username, password_hash, role, is_active)
VALUES (
    'System Administrator',
    'admin',
    '$2a$10$6uesMkY3rSJ4uf7FKYlHOOekhb0LZoeFOuacDtE2kIZ21Mn.r6Zim',
    'ADMIN',
    TRUE
);
