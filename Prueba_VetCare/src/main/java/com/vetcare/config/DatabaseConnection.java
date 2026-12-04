package com.vetcare.config;

import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.Properties;

/**
 * Gestor centralizado de conexiones JDBC hacia MySQL (esquema vetcare).
 * Lee las credenciales desde {@code db.properties} (externo si existe en el
 * directorio de ejecución, o interno en {@code /config/db.properties}).
 */
public final class DatabaseConnection {

    private static final String INTERNAL_CONFIG = "/config/db.properties";
    private static final Path EXTERNAL_CONFIG = Path.of("db.properties");

    private static String url;
    private static String user;
    private static String password;
    private static boolean initialized = false;

    private DatabaseConnection() {
    }

    public static synchronized void reloadConfig() {
        Properties props = new Properties();
        try (InputStream is = openConfigStream()) {
            if (is != null) {
                props.load(is);
            }
        } catch (IOException e) {
            throw new IllegalStateException("No se pudo leer la configuración de base de datos: " + e.getMessage(), e);
        }

        String host = props.getProperty("db.host", "localhost").trim();
        String port = props.getProperty("db.port", "3306").trim();
        String name = props.getProperty("db.name", "vetcare").trim();
        String params = props.getProperty(
                "db.params",
                "useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=America/Tegucigalpa&characterEncoding=UTF-8"
        ).trim();

        user = props.getProperty("db.user", "root").trim();
        password = props.getProperty("db.password", "");
        url = String.format("jdbc:mysql://%s:%s/%s?%s", host, port, name, params);
        initialized = true;
    }

    private static InputStream openConfigStream() throws IOException {
        if (Files.exists(EXTERNAL_CONFIG)) {
            return new FileInputStream(EXTERNAL_CONFIG.toFile());
        }
        return DatabaseConnection.class.getResourceAsStream(INTERNAL_CONFIG);
    }

    public static Connection getConnection() throws SQLException {
        if (!initialized) {
            reloadConfig();
        }
        return DriverManager.getConnection(url, user, password);
    }

    public static void updateCredentials(String host, String port, String dbName, String newUser, String newPassword) {
        String params = "useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=America/Tegucigalpa&characterEncoding=UTF-8";
        url = String.format("jdbc:mysql://%s:%s/%s?%s", host.trim(), port.trim(), dbName.trim(), params);
        user = newUser.trim();
        password = newPassword;
        initialized = true;
    }

    public static String getUrl() {
        if (!initialized) {
            reloadConfig();
        }
        return url;
    }

    public static String getUser() {
        if (!initialized) {
            reloadConfig();
        }
        return user;
    }

    public static boolean testConnection() {
        try (Connection conn = getConnection()) {
            return conn != null && !conn.isClosed();
        } catch (SQLException ex) {
            return false;
        }
    }
}
