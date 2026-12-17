package com.petcare.utils;

import java.io.*;
import java.nio.file.*;
import java.security.SecureRandom;
import java.util.*;

/** Single-host installation. Keep this append-only registry outside the web root. */
public final class PublicIds {
    private static final Path FILE = Path.of(System.getProperty("petcare.refs",
            Path.of(System.getProperty("user.home"), ".petcare", "refs-v1.tsv").toString()));
    private static final SecureRandom RANDOM = new SecureRandom();
    private static final Map<String,String> codes = new HashMap<>(), ids = new HashMap<>();
    private static long position;

    private PublicIds() {}

    private static String kind(String name) {
        return switch(name) {
            case "lich-hen" -> "appointment";
            case "thu-cung" -> "pet";
            case "phong" -> "room";
            case "ca-lam-viec" -> "shift";
            case "dich-vu" -> "service";
            default -> name;
        };
    }

    public static synchronized String code(String type, Object value) {
        if (value == null || value.toString().isBlank()) return "";
        String key = kind(type) + ":" + Integer.parseInt(value.toString());
        if (!codes.containsKey(key)) sync(key);
        return codes.get(key);
    }

    public static synchronized String lookup(String type, String code) {
        if (code == null || !code.matches("[1-9][0-9]{8}")) return null;
        if (!ids.containsKey(code)) sync(null);
        String key = ids.get(code);
        String prefix = kind(type) + ":";
        return key != null && key.startsWith(prefix) ? key.substring(prefix.length()) : null;
    }

    public static String resolve(String type, String code) {
        String id = lookup(type, code);
        if (id == null) throw new IllegalArgumentException("Mã tham chiếu không hợp lệ.");
        return id;
    }

    // Earlier PayOS orders were issued before the reference registry existed.
    public static synchronized long gatewayOrder(long paymentId) {
        sync(null);
        return Long.parseLong(codes.getOrDefault("payos:" + paymentId, Long.toString(paymentId)));
    }

    public static String notification(String message) {
        if (message == null) return "";
        return message.replaceAll("#[0-9]{1,8}\\b", "").replaceAll(" +([.,])", "$1");
    }

    private static void sync(String key) {
        try {
            Files.createDirectories(FILE.getParent());
            try (RandomAccessFile file = new RandomAccessFile(FILE.toFile(), "rw");
                 var lock = file.getChannel().lock()) {
                if (position > file.length()) throw new IOException("Missing reference history");
                file.seek(position);
                String line;
                while ((line = file.readLine()) != null) {
                    String[] pair = line.split("\\t");
                    if (pair.length != 2 || !pair[1].matches("[1-9][0-9]{8}"))
                        throw new IOException("Invalid reference registry");
                    codes.put(pair[0], pair[1]);
                    ids.put(pair[1], pair[0]);
                }
                if (key != null && !codes.containsKey(key)) {
                    String code;
                    do {
                        code = Integer.toString(100000000 + RANDOM.nextInt(900000000));
                    } while (ids.containsKey(code) || key.endsWith(":" + code));
                    file.writeBytes(key + "\t" + code + "\n");
                    codes.put(key, code);
                    ids.put(code, key);
                }
                position = file.getFilePointer();
            }
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
    }
}
