package com.cafe.dto;

import com.cafe.model.Category;

public class CategoryResponse {

    private long id;
    private String name;
    private String description;
    private boolean active;
    private String createdAt;

    public CategoryResponse() {}

    public static CategoryResponse from(Category c) {
        CategoryResponse r = new CategoryResponse();
        r.id          = c.getId();
        r.name        = c.getName();
        r.description = c.getDescription();
        r.active      = c.isActive();
        r.createdAt   = c.getCreatedAt() != null ? c.getCreatedAt().toString() : null;
        return r;
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public boolean isActive() { return active; }
    public void setActive(boolean active) { this.active = active; }

    public String getCreatedAt() { return createdAt; }
    public void setCreatedAt(String createdAt) { this.createdAt = createdAt; }
}
