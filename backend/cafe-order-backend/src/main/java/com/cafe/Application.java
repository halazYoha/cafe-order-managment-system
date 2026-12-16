
package com.cafe;

import com.cafe.config.FlywayConfig;
import com.cafe.security.AuthFilter;
import org.glassfish.grizzly.http.server.HttpServer;
import org.glassfish.jersey.grizzly2.httpserver.GrizzlyHttpServerFactory;
import org.glassfish.jersey.server.ResourceConfig;

import java.net.URI;

public class Application {

    private static final String BASE_URI = "http://localhost:8080/api/";

    public static void main(String[] args) {

        // Run database migrations before starting the server
        FlywayConfig.migrate();

        ResourceConfig config = new ResourceConfig();

        config.packages("com.cafe.controller");
        config.register(AuthFilter.class);

        HttpServer server = GrizzlyHttpServerFactory.createHttpServer(
                URI.create(BASE_URI),
                config);

        System.out.println("Cafe Order Management API is running...");
        System.out.println("Server URL: " + BASE_URI);
    }
}
