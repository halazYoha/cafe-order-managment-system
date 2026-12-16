package com.cafe.dto;

import com.cafe.model.MenuItem;

import java.math.BigDecimal;

public class MenuItemResponse {

    private long id;
    private long categoryId;
    private String categoryName;
    private String name;
    private String description;
    private BigDecimal price;      // ETB
    private boolean available;
    private String createdAt;

    public MenuItemResponse() {}

    public static MenuItemResponse from(MenuItem m) {
        MenuItemResponse r = new MenuItemResponse();
        r.id           = m.getId();
        r.categoryId   = m.getCategoryId();
        r.categoryName = m.getCategoryName();
        r.name         = m.getName();
        r.description  = m.getDescription();
        r.price        = m.getPrice();
        r.available    = m.isAvailable();
        r.createdAt    = m.getCreatedAt() != null ? m.getCreatedAt().toString() : null;
        return r;
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public long getCategoryId() { return categoryId; }
    public void setCategoryId(long categoryId) { this.categoryId = categoryId; }

    public String getCategoryName() { return categoryName; }
    public void setCategoryName(String categoryName) { this.categoryName = categoryName; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public BigDecimal getPrice() { return price; }
    public void setPrice(BigDecimal price) { this.price = price; }

    public boolean isAvailable() { return available; }
    public void setAvailable(boolean available) { this.available = available; }

    public String getCreatedAt() { return createdAt; }
    public void setCreatedAt(String createdAt) { this.createdAt = createdAt; }
}
