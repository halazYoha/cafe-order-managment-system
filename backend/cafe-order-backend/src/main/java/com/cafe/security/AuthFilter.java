package com.cafe.security;

import jakarta.annotation.Priority;
import jakarta.ws.rs.Priorities;
import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.container.ContainerRequestFilter;
import jakarta.ws.rs.core.HttpHeaders;
import jakarta.ws.rs.core.Response;
import jakarta.ws.rs.ext.Provider;

@Provider
@Priority(Priorities.AUTHENTICATION)
public class AuthFilter implements ContainerRequestFilter {

    private static final String BEARER_PREFIX = "Bearer ";

    @Override
    public void filter(ContainerRequestContext requestContext) {

        String path = requestContext.getUriInfo().getPath();

        // Allow unauthenticated access to login and health check
        if (path.equals("auth/login") || path.equals("health")) {
            return;
        }

        String authHeader = requestContext.getHeaderString(HttpHeaders.AUTHORIZATION);

        if (authHeader == null || !authHeader.startsWith(BEARER_PREFIX)) {
            abort(requestContext, "Missing or invalid Authorization header");
            return;
        }

        String token = authHeader.substring(BEARER_PREFIX.length()).trim();

        if (!JwtUtil.isValid(token)) {
            abort(requestContext, "Invalid or expired token");
            return;
        }

        // Inject user info into request properties for use in controllers
        requestContext.setProperty("userId",   JwtUtil.getUserId(token));
        requestContext.setProperty("username", JwtUtil.getUsername(token));
        requestContext.setProperty("role",     JwtUtil.getRole(token));
    }

    private void abort(ContainerRequestContext ctx, String message) {
        ctx.abortWith(
            Response.status(Response.Status.UNAUTHORIZED)
                    .entity("{\"error\":\"" + message + "\"}")
                    .header("Content-Type", "application/json")
                    .build()
        );
    }
}
