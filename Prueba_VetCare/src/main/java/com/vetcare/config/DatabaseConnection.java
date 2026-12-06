package com.vetcare.config;

import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.Properties;

/**
 * Gestor centralizado de conexiones JDBC hacia MySQL (esquema vetcare).
 * Lee la configuración base desde {@code /config/db.properties} y permite
 * establecer la contraseña (y parámetros del servidor) en tiempo de ejecución
 * desde la pantalla de inicio de sesión sin guardar contraseñas en el repositorio.
 */
public final class DatabaseConnection {

    private static final String INTERNAL_CONFIG = "/config/db.properties";
    private static final Path EXTERNAL_CONFIG = Path.of("db.properties");
    private static final String DEFAULT_PARAMS =
            "useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=America/Tegucigalpa&characterEncoding=UTF-8";

    private static String host = "localhost";
    private static String port = "3306";
    private static String dbName = "vetcare";
    private static String params = DEFAULT_PARAMS;
    private static String url;
    private static String user = "root";
    private static String password = "";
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

        host = props.getProperty("db.host", "localhost").trim();
        port = props.getProperty("db.port", "3306").trim();
        dbName = props.getProperty("db.name", "vetcare").trim();
        params = props.getProperty("db.params", DEFAULT_PARAMS).trim();
        user = props.getProperty("db.user", "root").trim();
        password = props.getProperty("db.password", "");
        rebuildUrl();
        initialized = true;
    }

    private static void ensureInitialized() {
        if (!initialized) {
            reloadConfig();
        }
    }

    private static void rebuildUrl() {
        url = String.format("jdbc:mysql://%s:%s/%s?%s", host, port, dbName, params);
    }

    private static InputStream openConfigStream() throws IOException {
        if (Files.exists(EXTERNAL_CONFIG)) {
            return new FileInputStream(EXTERNAL_CONFIG.toFile());
        }
        return DatabaseConnection.class.getResourceAsStream(INTERNAL_CONFIG);
    }

    public static Connection getConnection() throws SQLException {
        ensureInitialized();
        return DriverManager.getConnection(url, user, password);
    }

    public static synchronized void setPassword(String newPassword) {
        ensureInitialized();
        password = newPassword != null ? newPassword : "";
    }

    public static synchronized void updateCredentials(String newHost, String newPort, String newDbName,
                                                      String newUser, String newPassword) {
        ensureInitialized();
        host = newHost != null && !newHost.isBlank() ? newHost.trim() : "localhost";
        port = newPort != null && !newPort.isBlank() ? newPort.trim() : "3306";
        dbName = newDbName != null && !newDbName.isBlank() ? newDbName.trim() : "vetcare";
        user = newUser != null && !newUser.isBlank() ? newUser.trim() : "root";
        password = newPassword != null ? newPassword : "";
        rebuildUrl();
        initialized = true;
    }

    public static String getHost() {
        ensureInitialized();
        return host;
    }

    public static String getPort() {
        ensureInitialized();
        return port;
    }

    public static String getDbName() {
        ensureInitialized();
        return dbName;
    }

    public static String getUrl() {
        ensureInitialized();
        return url;
    }

    public static String getUser() {
        ensureInitialized();
        return user;
    }

    public static String getPassword() {
        ensureInitialized();
        return password;
    }

    public static String getConnectionSummary() {
        ensureInitialized();
        return user + "@" + host + ":" + port + "/" + dbName;
    }

    public static synchronized void saveLocalConfig() throws IOException {
        ensureInitialized();
        Properties props = new Properties();
        props.setProperty("db.host", host);
        props.setProperty("db.port", port);
        props.setProperty("db.name", dbName);
        props.setProperty("db.user", user);
        props.setProperty("db.password", password);
        props.setProperty("db.params", params);
        try (OutputStream os = new FileOutputStream(EXTERNAL_CONFIG.toFile())) {
            props.store(os, "Configuración local MySQL VetCare (ignorada por Git)");
        }
    }

    public static boolean testConnection() {
        try (Connection conn = getConnection()) {
            return conn != null && !conn.isClosed();
        } catch (SQLException ex) {
            return false;
        }
    }
}
