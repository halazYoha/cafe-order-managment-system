package com.cafe.dto;

public class UpdateUserRequest {

    private String fullName;
    private String username;
    private String role;
    private Boolean active;

    public UpdateUserRequest() {}

    public String getFullName()              { return fullName; }
    public void setFullName(String fullName) { this.fullName = fullName; }

    public String getUsername()              { return username; }
    public void setUsername(String username) { this.username = username; }

    public String getRole()                  { return role; }
    public void setRole(String role)         { this.role = role; }

    public Boolean getActive()               { return active; }
    public void setActive(Boolean active)    { this.active = active; }
}
