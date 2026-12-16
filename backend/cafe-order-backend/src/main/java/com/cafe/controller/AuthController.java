package com.cafe.controller;

import com.cafe.dto.LoginRequest;
import com.cafe.dto.LoginResponse;
import com.cafe.dto.RegisterRequest;
import com.cafe.dto.RegisterResponse;
import com.cafe.dto.UserResponse;
import com.cafe.model.Role;
import com.cafe.model.User;
import com.cafe.repository.UserRepository;
import com.cafe.security.JwtUtil;
import jakarta.ws.rs.*;
import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.core.Context;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import org.mindrot.jbcrypt.BCrypt;

import java.sql.SQLException;
import java.util.Optional;

@Path("/auth")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
public class AuthController {

    private final UserRepository userRepository = new UserRepository();

    // -------------------------------------------------------
    // POST /api/auth/login
    // Open to everyone — no token required
    // -------------------------------------------------------
    @POST
    @Path("/login")
    public Response login(LoginRequest request) {

        // Basic input validation
        if (request == null
                || isBlank(request.getUsername())
                || isBlank(request.getPassword())) {
            return badRequest("Username and password are required");
        }

        try {
            Optional<User> found = userRepository.findByUsername(
                    request.getUsername().trim());

            // Use the same error message for both "not found" and "wrong password"
            // to avoid revealing which accounts exist
            if (found.isEmpty()) {
                return unauthorized("Invalid username or password");
            }

            User user = found.get();

            if (!user.isActive()) {
                return unauthorized("Account is deactivated");
            }

            if (!BCrypt.checkpw(request.getPassword(), user.getPasswordHash())) {
                return unauthorized("Invalid username or password");
            }

            String token = JwtUtil.generateToken(
                    user.getId(), user.getUsername(), user.getRole());

            LoginResponse body = new LoginResponse(
                    token,
                    user.getId(),
                    user.getUsername(),
                    user.getFullName(),
                    user.getRole());

            return Response.ok(body).build();

        } catch (SQLException e) {
            return serverError("Login failed: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // GET /api/auth/me
    // Returns the current authenticated user's profile
    // All roles — token required
    // -------------------------------------------------------
    @GET
    @Path("/me")
    public Response me(@Context ContainerRequestContext ctx) {

        long callerId = (long) ctx.getProperty("userId");

        try {
            Optional<User> found = userRepository.findById(callerId);
            if (found.isEmpty()) {
                return unauthorized("User account no longer exists");
            }
            return Response.ok(UserResponse.from(found.get())).build();

        } catch (SQLException e) {
            return serverError("Failed to retrieve profile: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // POST /api/auth/register
    // Admin only — token required, role must be ADMIN
    // -------------------------------------------------------
    @POST
    @Path("/register")
    public Response register(RegisterRequest request,
                             @Context ContainerRequestContext ctx) {

        // Role check — only ADMIN can register new staff
        String callerRole = (String) ctx.getProperty("role");
        if (!Role.ADMIN.equals(callerRole)) {
            return Response.status(Response.Status.FORBIDDEN)
                    .entity("{\"error\":\"Only admins can register new users\"}")
                    .build();
        }

        // Input validation
        if (request == null
                || isBlank(request.getFullName())
                || isBlank(request.getUsername())
                || isBlank(request.getPassword())
                || isBlank(request.getRole())) {
            return badRequest("fullName, username, password, and role are required");
        }

        String role = request.getRole().trim().toUpperCase();
        if (!Role.isValid(role)) {
            return badRequest("Role must be ADMIN, CASHIER, WAITER, or WORKER");
        }

        if (request.getPassword().length() < 6) {
            return badRequest("Password must be at least 6 characters");
        }

        try {
            if (userRepository.existsByUsername(request.getUsername().trim())) {
                return Response.status(Response.Status.CONFLICT)
                        .entity("{\"error\":\"Username already taken\"}")
                        .build();
            }

            String hash = BCrypt.hashpw(request.getPassword(), BCrypt.gensalt());

            com.cafe.model.User saved = userRepository.save(
                    request.getFullName().trim(),
                    request.getUsername().trim(),
                    hash,
                    role);

            RegisterResponse body = new RegisterResponse(
                    saved.getId(),
                    saved.getFullName(),
                    saved.getUsername(),
                    saved.getRole(),
                    saved.isActive());

            return Response.status(Response.Status.CREATED).entity(body).build();

        } catch (SQLException e) {
            return serverError("Registration failed: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // Helpers
    // -------------------------------------------------------
    private boolean isBlank(String s) {
        return s == null || s.trim().isEmpty();
    }

    private Response badRequest(String message) {
        return Response.status(Response.Status.BAD_REQUEST)
                .entity("{\"error\":\"" + message + "\"}")
                .build();
    }

    private Response unauthorized(String message) {
        return Response.status(Response.Status.UNAUTHORIZED)
                .entity("{\"error\":\"" + message + "\"}")
                .build();
    }

    private Response serverError(String message) {
        return Response.status(Response.Status.INTERNAL_SERVER_ERROR)
                .entity("{\"error\":\"" + message + "\"}")
                .build();
    }
}
