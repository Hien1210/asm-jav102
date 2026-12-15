package com.petcare.utils;

import java.io.IOException;
import java.io.InputStream;
import java.net.URL;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.CodeSource;
import java.util.Properties;

public final class ConfigUtil {
    private static final String LOCAL_CONFIG_FILE = "application-local.properties";
    private static final Properties EXTERNAL = new Properties();
    private static final Properties SETTINGS = load();

    private ConfigUtil() { }

    private static Properties load() {
        Properties settings = new Properties();
        try {
            try (InputStream input = ConfigUtil.class.getClassLoader()
                    .getResourceAsStream("application.properties")) {
                if (input != null) settings.load(input);
            }
            Path externalPath = resolveExternalPath(System.getProperty("petcare.config"));
            if (externalPath != null && Files.isRegularFile(externalPath)) {
                try (InputStream input = Files.newInputStream(externalPath)) {
                    EXTERNAL.load(input);
                    settings.putAll(EXTERNAL);
                }
            }
            return settings;
        } catch (IOException e) {
            throw new IllegalStateException("Cannot load database configuration.", e);
        }
    }

    private static Path resolveExternalPath(String configuredPath) {
        if (configuredPath != null && !configuredPath.isBlank()) {
            return Path.of(configuredPath.trim());
        }
        String envPath = System.getenv("PETCARE_CONFIG");
        if (envPath != null && !envPath.isBlank()) {
            return Path.of(envPath.trim());
        }
        Path cwdCandidate = Path.of(LOCAL_CONFIG_FILE);
        if (Files.isRegularFile(cwdCandidate)) {
            return cwdCandidate;
        }
        // When launched via SmartTomcat/IDE, working directory may be CATALINA_BASE or Tomcat/bin
        // while classes are loaded from <project-root>/target/classes.
        try {
            CodeSource codeSource = ConfigUtil.class.getProtectionDomain().getCodeSource();
            URL location = codeSource != null ? codeSource.getLocation() : null;
            if (location != null) {
                Path dir = Path.of(location.toURI());
                if (!Files.isDirectory(dir)) {
                    dir = dir.getParent();
                }
                for (int depth = 0; dir != null && depth < 12; depth++, dir = dir.getParent()) {
                    Path candidate = dir.resolve(LOCAL_CONFIG_FILE);
                    if (Files.isRegularFile(candidate)) {
                        return candidate;
                    }
                }
            }
        } catch (Exception ignored) {
            // Fall back to classpath/system properties when code-source URI is unavailable.
        }
        return null;
    }

    public static String get(String key, String environment, String fallback) {
        // An explicitly selected external file takes precedence over inherited environment.
        if (EXTERNAL.containsKey(key)) return EXTERNAL.getProperty(key);
        if (environment != null && !environment.isBlank()) {
            String value = System.getenv(environment);
            if (value != null && !value.isBlank()) return value;
            String prop = System.getProperty(environment);
            if (prop != null && !prop.isBlank()) return prop;
        }
        String keyProp = System.getProperty(key);
        if (keyProp != null && !keyProp.isBlank()) return keyProp;
        return SETTINGS.getProperty(key, fallback);
    }
}