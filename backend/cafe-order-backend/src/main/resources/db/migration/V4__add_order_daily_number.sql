-- ==========================================
-- V4: Add daily order number to orders table
-- Resets to 1 each day, used for display
-- Internal id remains for FK integrity
-- ==========================================

ALTER TABLE orders
    ADD COLUMN daily_order_number INTEGER NOT NULL DEFAULT 0;

-- Back-fill existing orders (if any) with a placeholder of 0
-- New orders will always compute the correct daily number at insert time
