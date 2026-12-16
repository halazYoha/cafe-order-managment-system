-- ==========================================
-- V3: Split CASHIER_WAITER into two roles
-- New roles: CASHIER, WAITER
-- ==========================================

ALTER TABLE users
    DROP CONSTRAINT users_role_check;

ALTER TABLE users
    ADD CONSTRAINT users_role_check
        CHECK (role IN ('ADMIN', 'CASHIER', 'WAITER', 'WORKER'));
