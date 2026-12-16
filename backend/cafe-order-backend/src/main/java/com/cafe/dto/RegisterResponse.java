package com.cafe.dto;

public class RegisterResponse {

    private long id;
    private String fullName;
    private String username;
    private String role;
    private boolean active;

    public RegisterResponse() {}

    public RegisterResponse(long id, String fullName,
                            String username, String role, boolean active) {
        this.id       = id;
        this.fullName = fullName;
        this.username = username;
        this.role     = role;
        this.active   = active;
    }

    public long getId()         { return id; }
    public void setId(long id)  { this.id = id; }

    public String getFullName() { return fullName; }
    public void setFullName(String fullName) { this.fullName = fullName; }

    public String getUsername() { return username; }
    public void setUsername(String username) { this.username = username; }

    public String getRole()     { return role; }
    public void setRole(String role) { this.role = role; }

    public boolean isActive()   { return active; }
    public void setActive(boolean active) { this.active = active; }
}
