package com.cafe.dto;

import com.cafe.model.User;

public class UserResponse {

    private long   id;
    private String fullName;
    private String username;
    private String role;
    private boolean active;
    private String createdAt;

    public UserResponse() {}

    public static UserResponse from(User u) {
        UserResponse r = new UserResponse();
        r.id        = u.getId();
        r.fullName  = u.getFullName();
        r.username  = u.getUsername();
        r.role      = u.getRole();
        r.active    = u.isActive();
        r.createdAt = u.getCreatedAt() != null ? u.getCreatedAt().toString() : null;
        return r;
    }

    public long getId()                      { return id; }
    public void setId(long id)               { this.id = id; }

    public String getFullName()              { return fullName; }
    public void setFullName(String fullName) { this.fullName = fullName; }

    public String getUsername()              { return username; }
    public void setUsername(String username) { this.username = username; }

    public String getRole()                  { return role; }
    public void setRole(String role)         { this.role = role; }

    public boolean isActive()                { return active; }
    public void setActive(boolean active)    { this.active = active; }

    public String getCreatedAt()             { return createdAt; }
    public void setCreatedAt(String createdAt) { this.createdAt = createdAt; }
}
