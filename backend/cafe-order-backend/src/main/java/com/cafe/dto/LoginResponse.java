package com.cafe.dto;

public class LoginResponse {

    private String token;
    private long userId;
    private String username;
    private String fullName;
    private String role;

    public LoginResponse() {}

    public LoginResponse(String token, long userId,
                         String username, String fullName, String role) {
        this.token    = token;
        this.userId   = userId;
        this.username = username;
        this.fullName = fullName;
        this.role     = role;
    }

    public String getToken()    { return token; }
    public void setToken(String token) { this.token = token; }

    public long getUserId()     { return userId; }
    public void setUserId(long userId) { this.userId = userId; }

    public String getUsername() { return username; }
    public void setUsername(String username) { this.username = username; }

    public String getFullName() { return fullName; }
    public void setFullName(String fullName) { this.fullName = fullName; }

    public String getRole()     { return role; }
    public void setRole(String role) { this.role = role; }
}
