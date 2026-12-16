package com.cafe.controller;

import com.cafe.dto.*;
import com.cafe.model.MenuItem;
import com.cafe.model.Order;
import com.cafe.model.Role;
import com.cafe.repository.MenuItemRepository;
import com.cafe.repository.OrderRepository;
import com.cafe.repository.OrderRepository.DailySummary;
import com.cafe.util.ApiResponse;
import jakarta.ws.rs.*;
import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.core.Context;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;

import java.time.LocalDate;
import java.util.*;
import java.util.stream.Collectors;
import java.sql.SQLException;

@Path("/orders")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
public class OrderController {

    private final OrderRepository    orderRepo    = new OrderRepository();
    private final MenuItemRepository menuItemRepo = new MenuItemRepository();

    // Valid statuses and their allowed transitions
    private static final List<String> STATUS_FLOW =
            List.of("PENDING", "PREPARING", "COMPLETED");

    // -------------------------------------------------------
    // GET /api/orders/summary
    // CASHIER/WAITER → their own summary
    // ADMIN          → whole cafe summary
    // Must be declared before /{id} to avoid path conflict
    // -------------------------------------------------------
    @GET
    @Path("/summary")
    public Response getDailySummary(@Context ContainerRequestContext ctx) {

        String role     = (String) ctx.getProperty("role");
        long   callerId = (long)   ctx.getProperty("userId");

        try {
            Long userIdFilter = Role.ADMIN.equals(role) ? null : callerId;
            DailySummary summary = orderRepo.getDailySummary(userIdFilter);

            DailySummaryResponse body = new DailySummaryResponse(
                    LocalDate.now().toString(),
                    summary.completedOrders,
                    summary.totalSales);

            return ApiResponse.ok(body);

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to retrieve summary: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // GET /api/orders
    // Optional: ?status=PENDING
    // ADMIN/WORKER → all orders
    // CASHIER/WAITER → only their own orders
    // -------------------------------------------------------
    @GET
    public Response getAll(@QueryParam("status") String status,
                           @Context ContainerRequestContext ctx) {

        String role     = (String) ctx.getProperty("role");
        long   callerId = (long)   ctx.getProperty("userId");

        // Validate status filter
        if (status != null && !STATUS_FLOW.contains(status.toUpperCase())) {
            return ApiResponse.badRequest(
                    "Invalid status. Must be PENDING, PREPARING, or COMPLETED");
        }

        try {
            String statusFilter = status != null ? status.toUpperCase() : null;
            Long   userFilter   = (Role.ADMIN.equals(role) || Role.WORKER.equals(role))
                                  ? null : callerId;

            List<OrderResponse> body = orderRepo.findAll(statusFilter, userFilter)
                    .stream()
                    .map(OrderResponse::from)
                    .collect(Collectors.toList());

            return ApiResponse.ok(body);

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to retrieve orders: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // GET /api/orders/{id}
    // ADMIN/WORKER → any order
    // CASHIER/WAITER → only their own
    // -------------------------------------------------------
    @GET
    @Path("/{id}")
    public Response getById(@PathParam("id") long id,
                            @Context ContainerRequestContext ctx) {

        String role     = (String) ctx.getProperty("role");
        long   callerId = (long)   ctx.getProperty("userId");

        try {
            Optional<Order> found = orderRepo.findById(id);
            if (found.isEmpty()) {
                return ApiResponse.notFound("Order with ID " + id + " not found");
            }

            Order order = found.get();

            // Cashier/waiter can only see their own orders
            if (!canViewAnyOrder(role) && order.getUserId() != callerId) {
                return ApiResponse.forbidden("You do not have access to this order");
            }

            return ApiResponse.ok(OrderResponse.from(order));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to retrieve order: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // POST /api/orders
    // CASHIER, WAITER only
    // -------------------------------------------------------
    @POST
    public Response create(CreateOrderRequest request,
                           @Context ContainerRequestContext ctx) {

        String role     = (String) ctx.getProperty("role");
        long   callerId = (long)   ctx.getProperty("userId");

        if (!canCreateOrder(role)) {
            return ApiResponse.forbidden("Only cashiers and waiters can create orders");
        }

        Response validation = validateOrderItems(request == null ? null : request.getItems());
        if (validation != null) return validation;

        try {
            List<long[]> itemLines = buildItemLines(request.getItems());
            if (itemLines == null) {
                return ApiResponse.badRequest("One or more menu items were not found or are unavailable");
            }

            Order saved = orderRepo.save(callerId, itemLines);
            return ApiResponse.created(OrderResponse.from(saved));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to create order: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // PUT /api/orders/{id}
    // Update items — only the creator, only while PENDING
    // -------------------------------------------------------
    @PUT
    @Path("/{id}")
    public Response updateItems(@PathParam("id") long id,
                                CreateOrderRequest request,
                                @Context ContainerRequestContext ctx) {

        String role     = (String) ctx.getProperty("role");
        long   callerId = (long)   ctx.getProperty("userId");

        if (!canCreateOrder(role)) {
            return ApiResponse.forbidden("Only cashiers and waiters can edit orders");
        }

        Response validation = validateOrderItems(request == null ? null : request.getItems());
        if (validation != null) return validation;

        try {
            Optional<Order> found = orderRepo.findById(id);
            if (found.isEmpty()) {
                return ApiResponse.notFound("Order with ID " + id + " not found");
            }

            Order order = found.get();

            if (order.getUserId() != callerId) {
                return ApiResponse.forbidden("You can only edit your own orders");
            }

            if (!"PENDING".equals(order.getStatus())) {
                return ApiResponse.badRequest(
                        "Order cannot be edited — it is already " + order.getStatus());
            }

            List<long[]> itemLines = buildItemLines(request.getItems());
            if (itemLines == null) {
                return ApiResponse.badRequest("One or more menu items were not found or are unavailable");
            }

            Order updated = orderRepo.updateItems(id, itemLines);
            return ApiResponse.ok(OrderResponse.from(updated));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to update order: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // PUT /api/orders/{id}/status
    // WORKER only — must follow PENDING → PREPARING → COMPLETED
    // -------------------------------------------------------
    @PUT
    @Path("/{id}/status")
    public Response updateStatus(@PathParam("id") long id,
                                 UpdateOrderStatusRequest request,
                                 @Context ContainerRequestContext ctx) {

        String role = (String) ctx.getProperty("role");

        if (!Role.WORKER.equals(role)) {
            return ApiResponse.forbidden("Only workers can update order status");
        }

        if (request == null || isBlank(request.getStatus())) {
            return ApiResponse.badRequest("status is required");
        }

        String newStatus = request.getStatus().trim().toUpperCase();
        if (!STATUS_FLOW.contains(newStatus)) {
            return ApiResponse.badRequest(
                    "Invalid status. Must be PENDING, PREPARING, or COMPLETED");
        }

        try {
            Optional<Order> found = orderRepo.findById(id);
            if (found.isEmpty()) {
                return ApiResponse.notFound("Order with ID " + id + " not found");
            }

            String currentStatus = found.get().getStatus();
            if (!isValidTransition(currentStatus, newStatus)) {
                return ApiResponse.badRequest(
                        "Invalid status transition: " + currentStatus + " → " + newStatus +
                        ". Must follow PENDING → PREPARING → COMPLETED");
            }

            Optional<Order> updated = orderRepo.updateStatus(id, newStatus);
            return ApiResponse.ok(OrderResponse.from(updated.get()));

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to update order status: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // DELETE /api/orders/{id}
    // Cancel order — only creator, only while PENDING
    // -------------------------------------------------------
    @DELETE
    @Path("/{id}")
    public Response cancel(@PathParam("id") long id,
                           @Context ContainerRequestContext ctx) {

        String role     = (String) ctx.getProperty("role");
        long   callerId = (long)   ctx.getProperty("userId");

        if (!canCreateOrder(role)) {
            return ApiResponse.forbidden("Only cashiers and waiters can cancel orders");
        }

        try {
            Optional<Order> found = orderRepo.findById(id);
            if (found.isEmpty()) {
                return ApiResponse.notFound("Order with ID " + id + " not found");
            }

            Order order = found.get();

            if (order.getUserId() != callerId) {
                return ApiResponse.forbidden("You can only cancel your own orders");
            }

            if (!"PENDING".equals(order.getStatus())) {
                return ApiResponse.badRequest(
                        "Order cannot be cancelled — it is already " + order.getStatus());
            }

            orderRepo.delete(id);
            return ApiResponse.noContent();

        } catch (SQLException e) {
            return ApiResponse.serverError("Failed to cancel order: " + e.getMessage());
        }
    }

    // -------------------------------------------------------
    // Validation helpers
    // -------------------------------------------------------

    // Validate the items list from a create/update request
    private Response validateOrderItems(List<OrderItemRequest> items) {
        if (items == null || items.isEmpty()) {
            return ApiResponse.badRequest("Order must contain at least one item");
        }

        Set<Long> seen = new HashSet<>();
        for (int i = 0; i < items.size(); i++) {
            OrderItemRequest item = items.get(i);

            if (item.getMenuItemId() == null) {
                return ApiResponse.badRequest("Item at index " + i + ": menuItemId is required");
            }
            if (item.getQuantity() == null || item.getQuantity() < 1) {
                return ApiResponse.badRequest(
                        "Item at index " + i + ": quantity must be at least 1");
            }
            if (item.getQuantity() > 100) {
                return ApiResponse.badRequest(
                        "Item at index " + i + ": quantity cannot exceed 100");
            }
            if (!seen.add(item.getMenuItemId())) {
                return ApiResponse.badRequest(
                        "Duplicate menuItemId " + item.getMenuItemId() +
                        " — combine quantities into one entry");
            }
        }
        return null; // valid
    }

    // Verify every requested menu item exists and is available,
    // then return as long[] pairs { menuItemId, quantity }
    // Returns null if any item fails the check
    private List<long[]> buildItemLines(List<OrderItemRequest> items) throws SQLException {
        List<long[]> lines = new ArrayList<>();
        for (OrderItemRequest req : items) {
            Optional<MenuItem> found = menuItemRepo.findById(req.getMenuItemId());
            if (found.isEmpty() || !found.get().isAvailable()) return null;
            lines.add(new long[]{ req.getMenuItemId(), req.getQuantity() });
        }
        return lines;
    }

    // Status transition must move exactly one step forward
    private boolean isValidTransition(String current, String next) {
        int currentIdx = STATUS_FLOW.indexOf(current);
        int nextIdx    = STATUS_FLOW.indexOf(next);
        return nextIdx == currentIdx + 1;
    }

    private boolean canCreateOrder(String role) {
        return Role.CASHIER.equals(role) || Role.WAITER.equals(role);
    }

    private boolean canViewAnyOrder(String role) {
        return Role.ADMIN.equals(role) || Role.WORKER.equals(role);
    }

    private boolean isBlank(String s) {
        return s == null || s.trim().isEmpty();
    }
}
