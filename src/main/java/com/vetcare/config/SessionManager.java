package com.vetcare.config;

import com.vetcare.model.UsuarioSesion;

/**
 * Mantiene la sesión activa del usuario autenticado en memoria.
 */
public final class SessionManager {

    private static UsuarioSesion usuarioActual;

    private SessionManager() {
    }

    public static void iniciarSesion(UsuarioSesion usuario) {
        usuarioActual = usuario;
    }

    public static UsuarioSesion getUsuarioActual() {
        return usuarioActual;
    }

    public static void cerrarSesion() {
        usuarioActual = null;
    }

    public static boolean haySesionActiva() {
        return usuarioActual != null;
    }
}
