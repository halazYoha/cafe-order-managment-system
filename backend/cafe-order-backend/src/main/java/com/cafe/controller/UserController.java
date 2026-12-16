package com.cafe.controller;

import com.cafe.dto.ChangePasswordRequest;
import com.cafe.dto.RegisterRequest;
import com.cafe.dto.UpdateUserRequest;
import com.cafe.dto.UserResponse;
import com.cafe.model.Role;
import com.cafe.model.User;
import com.cafe.repository.UserRepository;
import com.cafe.util.ApiResponse;
import jakarta.ws.rs.*;
import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.core.Context;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import org.mindrot.jbcrypt.BCrypt;

import java.sql.SQLException;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

@Path("/users")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
public class UserController {

    private final UserRepository userRepo = new UserRepository();

    // -------------------------------------------------------
    // GET /api/users
    // Optional query param: ?role=CASHIER
    // ADMIN only
    // -------------------------------------------------------
    @GET
    public Response getAll(@QueryParam("role") String role,
                           @Context ContainerRequestContext ctx) {

        if (!isAdmin(ctx)) {
            return ApiResponse.forbidden("Only admins can view staff accounts");
        }

        // Validate the role filter if provided
        if (role != null && !role.trim().isEmpty() && !Role.isValid(role.trim().toUpperCase())) {
            return ApiResponse.badRequest("Invalid role filter. Must be ADMIN, CASHIER, WAITER, or WORKER");
        }

        try {
            String roleFilter = (role != null && !role.trim().isEmpty())
                    ? role.trim().toUpperCase() : null;

            List<UserResponse> body = userRepo.findAll(roleFilter)
                    .stream()
                    .map(UserResponse::from)
                    .collect(Collectors.toList());

            return ApiResponse.ok(body);

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to retrieve users: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // GET /api/users/{id}
    // ADMIN only
    // -------------------------------------------------------
    @GET
    @Path("/{id}")
    public Response getById(@PathParam("id") long id,
                            @Context ContainerRequestContext ctx) {

        if (!isAdmin(ctx)) {
            return ApiResponse.forbidden("Only admins can view staff accounts");
        }

        try {
            Optional<User> found = userRepo.findById(id);
            if (found.isEmpty()) {
                return ApiResponse.notFound("User with ID " + id + " not found");
            }
            return ApiResponse.ok(UserResponse.from(found.get()));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to retrieve user: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // POST /api/users
    // Register a new staff account — ADMIN only
    // -------------------------------------------------------
    @POST
    public Response create(RegisterRequest request,
                           @Context ContainerRequestContext ctx) {

        if (!isAdmin(ctx)) {
            return ApiResponse.forbidden("Only admins can register staff accounts");
        }

        Response validation = validateRegisterRequest(request);
        if (validation != null) return validation;

        String role = request.getRole().trim().toUpperCase();

        try {
            if (userRepo.existsByUsername(request.getUsername().trim())) {
                return ApiResponse.conflict(
                        "Username '" + request.getUsername().trim() + "' is already taken");
            }

            String hash = BCrypt.hashpw(request.getPassword(), BCrypt.gensalt());

            User saved = userRepo.save(
                    request.getFullName().trim(),
                    request.getUsername().trim(),
                    hash,
                    role);

            return ApiResponse.created(UserResponse.from(saved));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to create user: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // PUT /api/users/{id}
    // Update full name, username, role, and active flag — ADMIN only
    // -------------------------------------------------------
    @PUT
    @Path("/{id}")
    public Response update(@PathParam("id") long id,
                           UpdateUserRequest request,
                           @Context ContainerRequestContext ctx) {

        if (!isAdmin(ctx)) {
            return ApiResponse.forbidden("Only admins can update staff accounts");
        }

        Response validation = validateUpdateRequest(request);
        if (validation != null) return validation;

        String role = request.getRole().trim().toUpperCase();

        try {
            Optional<User> existing = userRepo.findById(id);
            if (existing.isEmpty()) {
                return ApiResponse.notFound("User with ID " + id + " not found");
            }

            // Prevent an admin from deactivating or demoting themselves
            long callerId = (long) ctx.getProperty("userId");
            if (callerId == id) {
                if (Boolean.FALSE.equals(request.getActive())) {
                    return ApiResponse.badRequest("You cannot deactivate your own account");
                }
                if (!Role.ADMIN.equals(role)) {
                    return ApiResponse.badRequest("You cannot change your own role");
                }
            }

            // Check username uniqueness against other users
            if (userRepo.existsByUsernameAndNotId(request.getUsername().trim(), id)) {
                return ApiResponse.conflict(
                        "Username '" + request.getUsername().trim() + "' is already taken");
            }

            boolean active = request.getActive() != null
                    ? request.getActive() : existing.get().isActive();

            Optional<User> updated = userRepo.update(
                    id,
                    request.getFullName().trim(),
                    request.getUsername().trim(),
                    role,
                    active);

            return ApiResponse.ok(UserResponse.from(updated.get()));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to update user: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // PUT /api/users/{id}/password
    // Reset a staff member's password — ADMIN only
    // -------------------------------------------------------
    @PUT
    @Path("/{id}/password")
    public Response changePassword(@PathParam("id") long id,
                                   ChangePasswordRequest request,
                                   @Context ContainerRequestContext ctx) {

        if (!isAdmin(ctx)) {
            return ApiResponse.forbidden("Only admins can reset passwords");
        }

        if (request == null || isBlank(request.getNewPassword())) {
            return ApiResponse.badRequest("newPassword is required");
        }

        if (request.getNewPassword().length() < 6) {
            return ApiResponse.badRequest("Password must be at least 6 characters");
        }

        try {
            if (userRepo.findById(id).isEmpty()) {
                return ApiResponse.notFound("User with ID " + id + " not found");
            }

            String hash = BCrypt.hashpw(request.getNewPassword(), BCrypt.gensalt());
            userRepo.updatePassword(id, hash);

            return ApiResponse.ok(new MessageBody("Password updated successfully"));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to update password: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // DELETE /api/users/{id}
    // ADMIN only — cannot delete own account
    // -------------------------------------------------------
    @DELETE
    @Path("/{id}")
    public Response delete(@PathParam("id") long id,
                           @Context ContainerRequestContext ctx) {

        if (!isAdmin(ctx)) {
            return ApiResponse.forbidden("Only admins can delete staff accounts");
        }

        long callerId = (long) ctx.getProperty("userId");
        if (callerId == id) {
            return ApiResponse.badRequest("You cannot delete your own account");
        }

        try {
            if (userRepo.findById(id).isEmpty()) {
                return ApiResponse.notFound("User with ID " + id + " not found");
            }

            userRepo.delete(id);
            return ApiResponse.noContent();

        } catch (SQLException e) {
            // FK RESTRICT — user has orders attached
            if (e.getMessage() != null && e.getMessage().contains("fk_orders_user")) {
                return ApiResponse.conflict(
                        "Cannot delete user — they have existing orders on record.");
            }
            return ApiResponse.serverError("Failed to delete user: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // Validation helpers
    // -------------------------------------------------------
    private Response validateRegisterRequest(RegisterRequest req) {
        if (req == null) {
            return ApiResponse.badRequest("Request body is required");
        }
        if (isBlank(req.getFullName())) {
            return ApiResponse.badRequest("fullName is required");
        }
        if (req.getFullName().trim().length() > 100) {
            return ApiResponse.badRequest("fullName must not exceed 100 characters");
        }
        if (isBlank(req.getUsername())) {
            return ApiResponse.badRequest("username is required");
        }
        if (req.getUsername().trim().length() > 50) {
            return ApiResponse.badRequest("username must not exceed 50 characters");
        }
        if (isBlank(req.getPassword())) {
            return ApiResponse.badRequest("password is required");
        }
        if (req.getPassword().length() < 6) {
            return ApiResponse.badRequest("password must be at least 6 characters");
        }
        if (isBlank(req.getRole())) {
            return ApiResponse.badRequest("role is required");
        }
        if (!Role.isValid(req.getRole().trim().toUpperCase())) {
            return ApiResponse.badRequest("role must be ADMIN, CASHIER, WAITER, or WORKER");
        }
        return null;
    }

    private Response validateUpdateRequest(UpdateUserRequest req) {
        if (req == null) {
            return ApiResponse.badRequest("Request body is required");
        }
        if (isBlank(req.getFullName())) {
            return ApiResponse.badRequest("fullName is required");
        }
        if (req.getFullName().trim().length() > 100) {
            return ApiResponse.badRequest("fullName must not exceed 100 characters");
        }
        if (isBlank(req.getUsername())) {
            return ApiResponse.badRequest("username is required");
        }
        if (req.getUsername().trim().length() > 50) {
            return ApiResponse.badRequest("username must not exceed 50 characters");
        }
        if (isBlank(req.getRole())) {
            return ApiResponse.badRequest("role is required");
        }
        if (!Role.isValid(req.getRole().trim().toUpperCase())) {
            return ApiResponse.badRequest("role must be ADMIN, CASHIER, WAITER, or WORKER");
        }
        return null;
    }

    private boolean isAdmin(ContainerRequestContext ctx) {
        return Role.ADMIN.equals(ctx.getProperty("role"));
    }

    private boolean isBlank(String s) {
        return s == null || s.trim().isEmpty();
    }

    // -------------------------------------------------------
    // Simple message wrapper for plain success responses
    // -------------------------------------------------------
    public static class MessageBody {
        private final String message;
        public MessageBody(String message) { this.message = message; }
        public String getMessage() { return message; }
    }
}
