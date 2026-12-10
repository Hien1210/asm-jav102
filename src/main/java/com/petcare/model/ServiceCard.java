package com.petcare.model;

import java.util.List;

public class ServiceCard {
    private final String category;
    private final String image;
    private final String badgeText;
    private final String title;
    private final String description;
    private final List<String> tags;
    private final String priceValue;
    private final String priceSuffix;
    private final String bookingQuery;

    public ServiceCard(String category, String image, String badgeText, String title, String description,
                       List<String> tags, String priceValue, String priceSuffix, String bookingQuery) {
        this.category = category;
        this.image = image;
        this.badgeText = badgeText;
        this.title = title;
        this.description = description;
        this.tags = tags;
        this.priceValue = priceValue;
        this.priceSuffix = priceSuffix;
        this.bookingQuery = bookingQuery;
    }

    public String getCategory() { return category; }
    public String getImage() { return image; }
    public String getBadgeText() { return badgeText; }
    public String getTitle() { return title; }
    public String getDescription() { return description; }
    public List<String> getTags() { return tags; }
    public String getPriceValue() { return priceValue; }
    public String getPriceSuffix() { return priceSuffix; }
    public String getBookingQuery() { return bookingQuery; }
}
