package com.vetcare.util;

import javafx.scene.control.Alert;
import javafx.scene.control.ButtonType;

import java.sql.SQLException;
import java.util.Optional;

/**
 * Diálogos estilizados y formateo amigable de errores SQL (incluidos SIGNAL
 * 45000).
 */
public final class AlertUtil {

    private AlertUtil() {
    }

    private static Alert crearAlerta(Alert.AlertType tipo, String titulo, String mensaje) {
        Alert alert = new Alert(tipo);
        alert.setTitle(titulo);
        alert.setHeaderText(null);
        alert.setContentText(mensaje);
        AppIconUtil.configurarDialogo(alert);
        return alert;
    }

    public static void info(String titulo, String mensaje) {
        crearAlerta(Alert.AlertType.INFORMATION, titulo, mensaje).showAndWait();
    }

    public static void warning(String titulo, String mensaje) {
        crearAlerta(Alert.AlertType.WARNING, titulo, mensaje).showAndWait();
    }

    public static void error(String titulo, String mensaje) {
        crearAlerta(Alert.AlertType.ERROR, titulo, mensaje).showAndWait();
    }

    public static void sqlError(String operacion, Exception ex) {
        String detalle = extraerMensajeAmigable(ex);
        error("Error al " + operacion, detalle);
    }

    public static boolean confirm(String titulo, String mensaje) {
        Optional<ButtonType> result = crearAlerta(Alert.AlertType.CONFIRMATION, titulo, mensaje).showAndWait();
        return result.isPresent() && result.get() == ButtonType.OK;
    }

    public static String extraerMensajeAmigable(Throwable ex) {
        if (ex instanceof SQLException sqlEx) {
            if ("45000".equals(sqlEx.getSQLState())) {
                return sqlEx.getMessage();
            }
            if (sqlEx.getErrorCode() == 1062) {
                return "Ya existe un registro duplicado con ese valor único.";
            }
            if (sqlEx.getErrorCode() == 1451 || sqlEx.getErrorCode() == 1452) {
                return "Error de integridad referencial: verifique los registros relacionados.";
            }
            if (sqlEx.getErrorCode() == 1045) {
                return "Acceso denegado a MySQL. Verifica usuario y contraseña en db.properties.";
            }
            return sqlEx.getMessage();
        }
        return ex.getMessage() != null ? ex.getMessage() : ex.getClass().getSimpleName();
    }
}
