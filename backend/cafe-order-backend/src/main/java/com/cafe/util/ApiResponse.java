package com.cafe.util;

import jakarta.ws.rs.core.Response;

/**
 * Central factory for consistent JSON error responses across all controllers.
 */
public class ApiResponse {

    private ApiResponse() {}

    public static Response ok(Object body) {
        return Response.ok(body).build();
    }

    public static Response created(Object body) {
        return Response.status(Response.Status.CREATED).entity(body).build();
    }

    public static Response noContent() {
        return Response.noContent().build();
    }

    public static Response badRequest(String message) {
        return error(Response.Status.BAD_REQUEST, message);
    }

    public static Response unauthorized(String message) {
        return error(Response.Status.UNAUTHORIZED, message);
    }

    public static Response forbidden(String message) {
        return error(Response.Status.FORBIDDEN, message);
    }

    public static Response notFound(String message) {
        return error(Response.Status.NOT_FOUND, message);
    }

    public static Response conflict(String message) {
        return error(Response.Status.CONFLICT, message);
    }

    public static Response serverError(String message) {
        return error(Response.Status.INTERNAL_SERVER_ERROR, message);
    }

    public static Response unprocessable(String message) {
        return error(422, message);
    }

    // -------------------------------------------------------
    // Helpers
    // -------------------------------------------------------
    private static Response error(Response.Status status, String message) {
        return Response.status(status)
                .entity(new ErrorBody(message))
                .build();
    }

    private static Response error(int statusCode, String message) {
        return Response.status(statusCode)
                .entity(new ErrorBody(message))
                .build();
    }

    // Inner class so Jackson serializes it as {"error":"..."}
    public static class ErrorBody {
        private final String error;
        public ErrorBody(String error) { this.error = error; }
        public String getError() { return error; }
    }
}
