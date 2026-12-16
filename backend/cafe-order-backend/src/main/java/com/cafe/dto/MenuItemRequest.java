package com.cafe.dto;

import java.math.BigDecimal;

public class MenuItemRequest {

    private Long categoryId;
    private String name;
    private String description;
    private BigDecimal price;      // in ETB
    private Boolean available;

    public MenuItemRequest() {}

    public Long getCategoryId() { return categoryId; }
    public void setCategoryId(Long categoryId) { this.categoryId = categoryId; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public BigDecimal getPrice() { return price; }
    public void setPrice(BigDecimal price) { this.price = price; }

    public Boolean getAvailable() { return available; }
    public void setAvailable(Boolean available) { this.available = available; }
}
