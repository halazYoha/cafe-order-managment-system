
package com.cafe.controller;

import jakarta.ws.rs.GET;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.MediaType;

@Path("/health")
public class HealthController {

    @GET
    @Produces(MediaType.APPLICATION_JSON)
    public String checkHealth() {
        return "{\"status\":\"UP\",\"message\":\"Cafe API is running\"}";
    }
}
