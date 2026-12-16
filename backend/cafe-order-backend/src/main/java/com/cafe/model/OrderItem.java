package com.cafe.model;

import java.math.BigDecimal;

public class OrderItem {

    private long       id;
    private long       orderId;
    private long       menuItemId;
    private String     menuItemName;
    private int        quantity;
    private BigDecimal unitPrice;

    public OrderItem() {}

    public long getId()                      { return id; }
    public void setId(long id)               { this.id = id; }

    public long getOrderId()                 { return orderId; }
    public void setOrderId(long orderId)     { this.orderId = orderId; }

    public long getMenuItemId()                      { return menuItemId; }
    public void setMenuItemId(long menuItemId)       { this.menuItemId = menuItemId; }

    public String getMenuItemName()                  { return menuItemName; }
    public void setMenuItemName(String menuItemName) { this.menuItemName = menuItemName; }

    public int getQuantity()                 { return quantity; }
    public void setQuantity(int quantity)    { this.quantity = quantity; }

    public BigDecimal getUnitPrice()                     { return unitPrice; }
    public void setUnitPrice(BigDecimal unitPrice)       { this.unitPrice = unitPrice; }
}
