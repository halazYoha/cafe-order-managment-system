package com.cafe.controller;

import com.cafe.dto.MenuItemRequest;
import com.cafe.dto.MenuItemResponse;
import com.cafe.model.MenuItem;
import com.cafe.model.Role;
import com.cafe.repository.CategoryRepository;
import com.cafe.repository.MenuItemRepository;
import com.cafe.util.ApiResponse;
import jakarta.ws.rs.*;
import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.core.Context;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

@Path("/menu-items")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
public class MenuItemController {

    private final MenuItemRepository menuItemRepo   = new MenuItemRepository();
    private final CategoryRepository categoryRepo   = new CategoryRepository();

    // -------------------------------------------------------
    // GET /api/menu-items
    // Optional query params:
    //   ?available=true  — only available items
    //   ?categoryId=1    — filter by category
    //   ?search=latte    — search by name
    // ADMIN sees all, others see available only by default
    // -------------------------------------------------------
    @GET
    public Response getAll(@QueryParam("available") Boolean available,
                           @QueryParam("categoryId") Long categoryId,
                           @QueryParam("search") String search,
                           @Context ContainerRequestContext ctx) {

        String role = (String) ctx.getProperty("role");

        try {
            List<MenuItem> items;

            if (search != null && !search.trim().isEmpty()) {
                items = menuItemRepo.search(search);
            } else if (categoryId != null) {
                items = menuItemRepo.findByCategoryId(categoryId);
            } else if (Role.ADMIN.equals(role)) {
                // Admin can pass ?available=true to filter, otherwise sees all
                items = (available != null && available)
                        ? menuItemRepo.findAllAvailable()
                        : menuItemRepo.findAll();
            } else {
                // Non-admin roles always see available items only
                items = menuItemRepo.findAllAvailable();
            }

            List<MenuItemResponse> body = items.stream()
                    .map(MenuItemResponse::from)
                    .collect(Collectors.toList());

            return ApiResponse.ok(body);

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to retrieve menu items: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // GET /api/menu-items/{id}
    // All authenticated roles
    // -------------------------------------------------------
    @GET
    @Path("/{id}")
    public Response getById(@PathParam("id") long id) {
        try {
            Optional<MenuItem> found = menuItemRepo.findById(id);
            if (found.isEmpty()) {
                return ApiResponse.notFound("Menu item with ID " + id + " not found");
            }
            return ApiResponse.ok(MenuItemResponse.from(found.get()));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to retrieve menu item: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // POST /api/menu-items
    // ADMIN only
    // -------------------------------------------------------
    @POST
    public Response create(MenuItemRequest request,
                           @Context ContainerRequestContext ctx) {

        String role = (String) ctx.getProperty("role");
        if (!Role.ADMIN.equals(role)) {
            return ApiResponse.forbidden("Only admins can add menu items");
        }

        // Input validation
        Response validation = validateRequest(request, false);
        if (validation != null) return validation;

        try {
            // Verify the category exists
            if (categoryRepo.findById(request.getCategoryId()).isEmpty()) {
                return ApiResponse.notFound(
                        "Category with ID " + request.getCategoryId() + " not found");
            }

            boolean available = request.getAvailable() != null
                    ? request.getAvailable() : true;

            MenuItem saved = menuItemRepo.save(
                    request.getCategoryId(),
                    request.getName(),
                    request.getDescription(),
                    request.getPrice(),
                    available);

            return ApiResponse.created(MenuItemResponse.from(saved));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to create menu item: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // PUT /api/menu-items/{id}
    // ADMIN only
    // -------------------------------------------------------
    @PUT
    @Path("/{id}")
    public Response update(@PathParam("id") long id,
                           MenuItemRequest request,
                           @Context ContainerRequestContext ctx) {

        String role = (String) ctx.getProperty("role");
        if (!Role.ADMIN.equals(role)) {
            return ApiResponse.forbidden("Only admins can update menu items");
        }

        // Input validation
        Response validation = validateRequest(request, false);
        if (validation != null) return validation;

        try {
            if (menuItemRepo.findById(id).isEmpty()) {
                return ApiResponse.notFound("Menu item with ID " + id + " not found");
            }

            if (categoryRepo.findById(request.getCategoryId()).isEmpty()) {
                return ApiResponse.notFound(
                        "Category with ID " + request.getCategoryId() + " not found");
            }

            boolean available = request.getAvailable() != null
                    ? request.getAvailable() : true;

            Optional<MenuItem> updated = menuItemRepo.update(
                    id,
                    request.getCategoryId(),
                    request.getName(),
                    request.getDescription(),
                    request.getPrice(),
                    available);

            return ApiResponse.ok(MenuItemResponse.from(updated.get()));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to update menu item: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // DELETE /api/menu-items/{id}
    // ADMIN only
    // -------------------------------------------------------
    @DELETE
    @Path("/{id}")
    public Response delete(@PathParam("id") long id,
                           @Context ContainerRequestContext ctx) {

        String role = (String) ctx.getProperty("role");
        if (!Role.ADMIN.equals(role)) {
            return ApiResponse.forbidden("Only admins can delete menu items");
        }

        try {
            if (menuItemRepo.findById(id).isEmpty()) {
                return ApiResponse.notFound("Menu item with ID " + id + " not found");
            }

            menuItemRepo.delete(id);
            return ApiResponse.noContent();

        } catch (SQLException e) {
            // FK RESTRICT — item is part of an existing order
            if (e.getMessage() != null && e.getMessage().contains("fk_order_items_menu_item")) {
                return ApiResponse.conflict(
                        "Cannot delete menu item — it is part of existing orders.");
            }
            return ApiResponse.serverError("Failed to delete menu item: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // Shared validation
    // -------------------------------------------------------
    private Response validateRequest(MenuItemRequest req, boolean isUpdate) {

        if (req == null) {
            return ApiResponse.badRequest("Request body is required");
        }

        if (req.getCategoryId() == null) {
            return ApiResponse.badRequest("categoryId is required");
        }

        if (isBlank(req.getName())) {
            return ApiResponse.badRequest("Menu item name is required");
        }

        if (req.getName().trim().length() > 150) {
            return ApiResponse.badRequest("Name must not exceed 150 characters");
        }

        if (req.getPrice() == null) {
            return ApiResponse.badRequest("Price is required (ETB)");
        }

        if (req.getPrice().compareTo(BigDecimal.ZERO) < 0) {
            return ApiResponse.badRequest("Price cannot be negative");
        }

        // Max realistic price guard (100,000 ETB)
        if (req.getPrice().compareTo(new BigDecimal("100000")) > 0) {
            return ApiResponse.badRequest("Price exceeds maximum allowed value (100,000 ETB)");
        }

        return null; // valid
    }

    private boolean isBlank(String s) {
        return s == null || s.trim().isEmpty();
    }
}
