package com.cafe.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;

public class JwtUtil {

    // Minimum 32 characters for HMAC-SHA256
    private static final String SECRET =
            "CafeOrderSecretKey2024!SuperSecure";

    private static final long EXPIRATION_MS =
            24 * 60 * 60 * 1000L; // 24 hours

    private static final SecretKey KEY =
            Keys.hmacShaKeyFor(SECRET.getBytes(StandardCharsets.UTF_8));

    // Generate a token for an authenticated user
    public static String generateToken(long userId,
                                       String username,
                                       String role) {
        return Jwts.builder()
                .subject(String.valueOf(userId))
                .claim("username", username)
                .claim("role", role)
                .issuedAt(new Date())
                .expiration(new Date(System.currentTimeMillis() + EXPIRATION_MS))
                .signWith(KEY)
                .compact();
    }

    // Parse and return claims from a valid token
    public static Claims parseToken(String token) {
        return Jwts.parser()
                .verifyWith(KEY)
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }

    // Validate a token — returns false if expired or tampered
    public static boolean isValid(String token) {
        try {
            parseToken(token);
            return true;
        } catch (JwtException | IllegalArgumentException e) {
            return false;
        }
    }

    // Extract the user ID from a valid token
    public static long getUserId(String token) {
        return Long.parseLong(parseToken(token).getSubject());
    }

    // Extract the role from a valid token
    public static String getRole(String token) {
        return parseToken(token).get("role", String.class);
    }

    // Extract the username from a valid token
    public static String getUsername(String token) {
        return parseToken(token).get("username", String.class);
    }
}
