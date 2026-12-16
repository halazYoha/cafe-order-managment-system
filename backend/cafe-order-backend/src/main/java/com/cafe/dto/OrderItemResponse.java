package com.cafe.dto;

import com.cafe.model.OrderItem;

import java.math.BigDecimal;

public class OrderItemResponse {

    private long       menuItemId;
    private String     menuItemName;
    private int        quantity;
    private BigDecimal unitPrice;
    private BigDecimal subtotal;

    public OrderItemResponse() {}

    public static OrderItemResponse from(OrderItem item) {
        OrderItemResponse r = new OrderItemResponse();
        r.menuItemId   = item.getMenuItemId();
        r.menuItemName = item.getMenuItemName();
        r.quantity     = item.getQuantity();
        r.unitPrice    = item.getUnitPrice();
        r.subtotal     = item.getUnitPrice()
                             .multiply(BigDecimal.valueOf(item.getQuantity()));
        return r;
    }

    public long getMenuItemId()                      { return menuItemId; }
    public void setMenuItemId(long menuItemId)       { this.menuItemId = menuItemId; }

    public String getMenuItemName()                  { return menuItemName; }
    public void setMenuItemName(String menuItemName) { this.menuItemName = menuItemName; }

    public int getQuantity()                         { return quantity; }
    public void setQuantity(int quantity)            { this.quantity = quantity; }

    public BigDecimal getUnitPrice()                     { return unitPrice; }
    public void setUnitPrice(BigDecimal unitPrice)       { this.unitPrice = unitPrice; }

    public BigDecimal getSubtotal()                      { return subtotal; }
    public void setSubtotal(BigDecimal subtotal)         { this.subtotal = subtotal; }
}
