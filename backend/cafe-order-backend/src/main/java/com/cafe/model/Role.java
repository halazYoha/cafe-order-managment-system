package com.cafe.model;

public final class Role {

    public static final String ADMIN   = "ADMIN";
    public static final String CASHIER = "CASHIER";
    public static final String WAITER  = "WAITER";
    public static final String WORKER  = "WORKER";

    private Role() {}

    public static boolean isValid(String role) {
        return ADMIN.equals(role)
                || CASHIER.equals(role)
                || WAITER.equals(role)
                || WORKER.equals(role);
    }
}
