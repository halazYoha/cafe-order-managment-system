
package com.cafe.config;

import org.flywaydb.core.Flyway;

public class FlywayConfig {

    public static void migrate() {

        Flyway flyway = Flyway.configure()
                .dataSource(
                        DatabaseConfig.getUrl(),
                        DatabaseConfig.getUsername(),
                        DatabaseConfig.getPassword())
                .locations("classpath:db/migration")
                .load();

        flyway.migrate();

        System.out.println("Database migrations completed!");
    }
}
