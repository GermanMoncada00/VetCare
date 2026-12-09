package com.vetcare.config;

import com.vetcare.dao.CatalogoTipo;
import com.vetcare.model.UsuarioSesion;
import com.vetcare.util.AlertUtil;

import java.util.Locale;
import java.util.Set;

/**
 * Control de acceso centralizado basado en el rol del usuario autenticado
 * (RBAC). Restringe tanto la generación dinámica del menú como el acceso
 * directo a vistas, controladores y operaciones de datos.
 */
public final class AccessControl {

    private static final Set<String> RUTAS_VETERINARIO = Set.of("citas", "consultas");
    private static final Set<String> RUTAS_RECEPCIONISTA = Set.of(
            "citas", "medicamentos", "cat:VACUNA", "pacientes", "facturas", "cierre_caja", "servicios"
    );

    private AccessControl() {
    }

    public static String getRolNormalizado() {
        UsuarioSesion u = SessionManager.getUsuarioActual();
        if (u == null || u.getNombreRol() == null) {
            return "";
        }
        return u.getNombreRol().trim().toUpperCase(Locale.ROOT);
    }

    public static boolean isAdmin() {
        String rol = getRolNormalizado();
        return rol.contains("ADMIN");
    }

    public static boolean isVeterinario() {
        String rol = getRolNormalizado();
        return rol.contains("VET");
    }

    public static boolean isRecepcionista() {
        String rol = getRolNormalizado();
        return rol.contains("RECEP");
    }

    public static Integer getIdVeterinarioSesion() {
        UsuarioSesion u = SessionManager.getUsuarioActual();
        return u != null ? u.getIdVeterinario() : null;
    }

    public static String getRutaInicial() {
        if (isVeterinario() || isRecepcionista()) {
            return "citas";
        }
        return "dashboard";
    }

    public static boolean puedeAcceder(String ruta) {
        if (ruta == null || ruta.isBlank()) {
            return false;
        }
        if (!SessionManager.haySesionActiva()) {
            return false;
        }
        if (isAdmin()) {
            return true;
        }
        if (isVeterinario()) {
            return RUTAS_VETERINARIO.contains(ruta);
        }
        if (isRecepcionista()) {
            return RUTAS_RECEPCIONISTA.contains(ruta);
        }
        // Otros roles personalizados conservan sus permisos estándar (sin administración de personal)
        return !"personal".equals(ruta);
    }

    public static boolean puedeVerMantenimiento() {
        if (!SessionManager.haySesionActiva()) {
            return false;
        }
        if (isAdmin()) {
            return true;
        }
        return !isVeterinario() && !isRecepcionista();
    }

    public static boolean puedeModificarMedicamentos() {
        return SessionManager.haySesionActiva() && !isRecepcionista() && !isVeterinario();
    }

    public static boolean puedeModificarCatalogo(CatalogoTipo tipo) {
        if (!SessionManager.haySesionActiva() || tipo == null) {
            return false;
        }
        if (isAdmin()) {
            return true;
        }
        return !isRecepcionista() && !isVeterinario();
    }

    public static boolean puedeModificarServicios() {
        return SessionManager.haySesionActiva() && !isRecepcionista() && !isVeterinario();
    }

    public static boolean puedeGestionarInventario() {
        return SessionManager.haySesionActiva() && !isRecepcionista() && !isVeterinario();
    }

    public static boolean puedeDesactivarRegistrosGenerales() {
        return SessionManager.haySesionActiva() && !isRecepcionista() && !isVeterinario();
    }

    public static boolean verificarAccesoConAlerta(String ruta) {
        if (puedeAcceder(ruta)) {
            return true;
        }
        AlertUtil.warning("Acceso denegado",
                "Tu rol (" + getRolNormalizado() + ") no tiene permisos para acceder a este módulo.");
        return false;
    }

    public static boolean verificarPermisoConAlerta(boolean permitido, String accion) {
        if (permitido) {
            return true;
        }
        AlertUtil.warning("Permiso insuficiente",
                "Tu rol (" + getRolNormalizado() + ") no tiene permisos para " + accion + ".");
        return false;
    }
}
