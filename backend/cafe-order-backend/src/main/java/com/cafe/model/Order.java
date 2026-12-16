package com.cafe.model;

import java.time.OffsetDateTime;
import java.util.ArrayList;
import java.util.List;

public class Order {

    private long            id;
    private int             dailyOrderNumber;
    private long            userId;
    private String          createdByUsername;
    private String          createdByFullName;
    private String          status;
    private OffsetDateTime  createdAt;
    private List<OrderItem> items = new ArrayList<>();

    public Order() {}

    public long getId()                          { return id; }
    public void setId(long id)                   { this.id = id; }

    public int getDailyOrderNumber()                       { return dailyOrderNumber; }
    public void setDailyOrderNumber(int dailyOrderNumber)  { this.dailyOrderNumber = dailyOrderNumber; }

    public long getUserId()                      { return userId; }
    public void setUserId(long userId)           { this.userId = userId; }

    public String getCreatedByUsername()                         { return createdByUsername; }
    public void setCreatedByUsername(String createdByUsername)   { this.createdByUsername = createdByUsername; }

    public String getCreatedByFullName()                         { return createdByFullName; }
    public void setCreatedByFullName(String createdByFullName)   { this.createdByFullName = createdByFullName; }

    public String getStatus()                    { return status; }
    public void setStatus(String status)         { this.status = status; }

    public OffsetDateTime getCreatedAt()                     { return createdAt; }
    public void setCreatedAt(OffsetDateTime createdAt)       { this.createdAt = createdAt; }

    public List<OrderItem> getItems()                        { return items; }
    public void setItems(List<OrderItem> items)              { this.items = items; }
}
