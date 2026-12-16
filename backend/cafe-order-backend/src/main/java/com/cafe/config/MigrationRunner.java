package com.cafe.config;

public class MigrationRunner {

    public static void main(String[] args) {

        try {
            System.out.println("Starting database migrations...");

            FlywayConfig.migrate();

            System.out.println("Migration completed successfully!");

        } catch (Exception e) {

            System.out.println("Migration failed!");
            e.printStackTrace();
        }
    }
}