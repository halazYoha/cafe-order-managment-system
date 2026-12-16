package com.cafe.dto;

import java.math.BigDecimal;

public class DailySummaryResponse {

    private String     date;
    private int        completedOrders;
    private BigDecimal totalSales;

    public DailySummaryResponse() {}

    public DailySummaryResponse(String date, int completedOrders, BigDecimal totalSales) {
        this.date            = date;
        this.completedOrders = completedOrders;
        this.totalSales      = totalSales;
    }

    public String getDate()                      { return date; }
    public void setDate(String date)             { this.date = date; }

    public int getCompletedOrders()                          { return completedOrders; }
    public void setCompletedOrders(int completedOrders)      { this.completedOrders = completedOrders; }

    public BigDecimal getTotalSales()                    { return totalSales; }
    public void setTotalSales(BigDecimal totalSales)     { this.totalSales = totalSales; }
}
