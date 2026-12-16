package com.cafe.dto;

import com.cafe.model.Order;

import java.math.BigDecimal;
import java.util.List;
import java.util.stream.Collectors;

public class OrderResponse {

    private long                    id;
    private int                     dailyOrderNumber;
    private String                  createdByUsername;
    private String                  createdByFullName;
    private String                  status;
    private String                  createdAt;
    private List<OrderItemResponse> items;
    private BigDecimal              totalPrice;

    public OrderResponse() {}

    public static OrderResponse from(Order order) {
        OrderResponse r = new OrderResponse();
        r.id                = order.getId();
        r.dailyOrderNumber  = order.getDailyOrderNumber();
        r.createdByUsername = order.getCreatedByUsername();
        r.createdByFullName = order.getCreatedByFullName();
        r.status            = order.getStatus();
        r.createdAt         = order.getCreatedAt() != null
                                ? order.getCreatedAt().toString() : null;
        r.items = order.getItems().stream()
                       .map(OrderItemResponse::from)
                       .collect(Collectors.toList());
        r.totalPrice = r.items.stream()
                              .map(OrderItemResponse::getSubtotal)
                              .reduce(BigDecimal.ZERO, BigDecimal::add);
        return r;
    }

    public long getId()                              { return id; }
    public void setId(long id)                       { this.id = id; }

    public int getDailyOrderNumber()                           { return dailyOrderNumber; }
    public void setDailyOrderNumber(int dailyOrderNumber)      { this.dailyOrderNumber = dailyOrderNumber; }

    public String getCreatedByUsername()                         { return createdByUsername; }
    public void setCreatedByUsername(String createdByUsername)   { this.createdByUsername = createdByUsername; }

    public String getCreatedByFullName()                         { return createdByFullName; }
    public void setCreatedByFullName(String createdByFullName)   { this.createdByFullName = createdByFullName; }

    public String getStatus()                        { return status; }
    public void setStatus(String status)             { this.status = status; }

    public String getCreatedAt()                     { return createdAt; }
    public void setCreatedAt(String createdAt)       { this.createdAt = createdAt; }

    public List<OrderItemResponse> getItems()                    { return items; }
    public void setItems(List<OrderItemResponse> items)          { this.items = items; }

    public BigDecimal getTotalPrice()                    { return totalPrice; }
    public void setTotalPrice(BigDecimal totalPrice)     { this.totalPrice = totalPrice; }
}
