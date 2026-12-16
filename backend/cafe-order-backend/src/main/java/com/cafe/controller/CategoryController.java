package com.cafe.controller;

import com.cafe.dto.CategoryRequest;
import com.cafe.dto.CategoryResponse;
import com.cafe.model.Category;
import com.cafe.model.Role;
import com.cafe.repository.CategoryRepository;
import com.cafe.util.ApiResponse;
import jakarta.ws.rs.*;
import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.core.Context;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;

import java.sql.SQLException;
import java.sql.SQLIntegrityConstraintViolationException;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

@Path("/categories")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
public class CategoryController {

    private final CategoryRepository categoryRepo = new CategoryRepository();

    // -------------------------------------------------------
    // GET /api/categories
    // ADMIN → all categories (active + inactive)
    // CASHIER, WAITER, WORKER → active only
    // -------------------------------------------------------
    @GET
    public Response getAll(@Context ContainerRequestContext ctx) {
        String role = (String) ctx.getProperty("role");
        try {
            List<Category> categories = Role.ADMIN.equals(role)
                    ? categoryRepo.findAll()
                    : categoryRepo.findAllActive();

            List<CategoryResponse> body = categories.stream()
                    .map(CategoryResponse::from)
                    .collect(Collectors.toList());

            return ApiResponse.ok(body);

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to retrieve categories: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // GET /api/categories/{id}
    // All authenticated roles
    // -------------------------------------------------------
    @GET
    @Path("/{id}")
    public Response getById(@PathParam("id") long id,
                            @Context ContainerRequestContext ctx) {
        try {
            Optional<Category> found = categoryRepo.findById(id);
            if (found.isEmpty()) {
                return ApiResponse.notFound("Category with ID " + id + " not found");
            }
            return ApiResponse.ok(CategoryResponse.from(found.get()));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to retrieve category: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // POST /api/categories
    // ADMIN only
    // -------------------------------------------------------
    @POST
    public Response create(CategoryRequest request,
                           @Context ContainerRequestContext ctx) {

        // Role check
        String role = (String) ctx.getProperty("role");
        if (!Role.ADMIN.equals(role)) {
            return ApiResponse.forbidden("Only admins can create categories");
        }

        // Input validation
        if (request == null || isBlank(request.getName())) {
            return ApiResponse.badRequest("Category name is required");
        }

        if (request.getName().trim().length() > 100) {
            return ApiResponse.badRequest("Category name must not exceed 100 characters");
        }

        try {
            if (categoryRepo.existsByName(request.getName())) {
                return ApiResponse.conflict(
                        "Category '" + request.getName().trim() + "' already exists");
            }

            Category saved = categoryRepo.save(
                    request.getName(), request.getDescription());

            return ApiResponse.created(CategoryResponse.from(saved));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to create category: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // PUT /api/categories/{id}
    // ADMIN only
    // -------------------------------------------------------
    @PUT
    @Path("/{id}")
    public Response update(@PathParam("id") long id,
                           CategoryRequest request,
                           @Context ContainerRequestContext ctx) {

        // Role check
        String role = (String) ctx.getProperty("role");
        if (!Role.ADMIN.equals(role)) {
            return ApiResponse.forbidden("Only admins can update categories");
        }

        // Input validation
        if (request == null || isBlank(request.getName())) {
            return ApiResponse.badRequest("Category name is required");
        }

        if (request.getName().trim().length() > 100) {
            return ApiResponse.badRequest("Category name must not exceed 100 characters");
        }

        try {
            // Check the category exists
            if (categoryRepo.findById(id).isEmpty()) {
                return ApiResponse.notFound("Category with ID " + id + " not found");
            }

            // Check name conflict with another category
            if (categoryRepo.existsByNameAndNotId(request.getName(), id)) {
                return ApiResponse.conflict(
                        "Category '" + request.getName().trim() + "' already exists");
            }

            // Default active to true if not supplied
            boolean active = true;

            Optional<Category> updated = categoryRepo.update(
                    id, request.getName(), request.getDescription(), active);

            return ApiResponse.ok(CategoryResponse.from(updated.get()));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to update category: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // DELETE /api/categories/{id}
    // ADMIN only
    // -------------------------------------------------------
    @DELETE
    @Path("/{id}")
    public Response delete(@PathParam("id") long id,
                           @Context ContainerRequestContext ctx) {

        // Role check
        String role = (String) ctx.getProperty("role");
        if (!Role.ADMIN.equals(role)) {
            return ApiResponse.forbidden("Only admins can delete categories");
        }

        try {
            if (categoryRepo.findById(id).isEmpty()) {
                return ApiResponse.notFound("Category with ID " + id + " not found");
            }

            categoryRepo.delete(id);
            return ApiResponse.noContent();

        } catch (SQLException e) {
            // FK RESTRICT violation — menu items still reference this category
            if (e.getMessage() != null && e.getMessage().contains("fk_menu_items_category")) {
                return ApiResponse.conflict(
                        "Cannot delete category — it still has menu items. " +
                        "Delete or move the items first.");
            }
            return ApiResponse.serverError("Failed to delete category: " + e.getMessage());
        }
    }

    private boolean isBlank(String s) {
        return s == null || s.trim().isEmpty();
    }
}
