package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.Empleado;
import com.vetcare.model.Usuario;
import com.vetcare.model.Veterinario;
import com.vetcare.util.PasswordUtil;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

public class PersonalDAO {

    // --- Empleados ---
    public List<Empleado> listarEmpleados(boolean incluirInactivos) throws SQLException {
        List<Empleado> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_empleado_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Empleado e = new Empleado();
                    e.setNumIdentidad(rs.getString("num_identidad_empleado"));
                    e.setNombre(rs.getString("nombre_empleado"));
                    e.setApellido(rs.getString("apellido_empleado"));
                    e.setTelefono(rs.getString("telefono_empleado"));
                    e.setCorreo(rs.getString("correo_electronico_empleado"));
                    e.setEstado(rs.getInt("estado") == 1);
                    e.setIdTipoEmpleado(rs.getInt("id_tipo_empleado"));
                    e.setNombreTipoEmpleado(rs.getString("nombre_tipo_empleado"));
                    lista.add(e);
                }
            }
        }
        return lista;
    }

    public Empleado obtenerEmpleadoPorId(String numIdentidad) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_empleado_obtener_por_id(?)}")) {
            cs.setString(1, numIdentidad);
            try (ResultSet rs = cs.executeQuery()) {
                if (rs.next()) {
                    Empleado e = new Empleado();
                    e.setNumIdentidad(rs.getString("num_identidad_empleado"));
                    e.setNombre(rs.getString("nombre_empleado"));
                    e.setApellido(rs.getString("apellido_empleado"));
                    e.setTelefono(rs.getString("telefono_empleado"));
                    e.setCorreo(rs.getString("correo_electronico_empleado"));
                    e.setEstado(rs.getInt("estado") == 1);
                    e.setIdTipoEmpleado(rs.getInt("id_tipo_empleado"));
                    e.setNombreTipoEmpleado(rs.getString("nombre_tipo_empleado"));
                    return e;
                }
            }
        }
        return null;
    }

    public void insertarEmpleado(Empleado e) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_empleado_insertar(?, ?, ?, ?, ?, ?)}")) {
            cs.setString(1, e.getNumIdentidad());
            cs.setString(2, e.getNombre());
            cs.setString(3, e.getApellido());
            cs.setString(4, e.getTelefono());
            cs.setString(5, e.getCorreo());
            cs.setInt(6, e.getIdTipoEmpleado());
            cs.execute();
        }
    }

    public void actualizarEmpleado(Empleado e) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_empleado_actualizar(?, ?, ?, ?, ?, ?)}")) {
            cs.setString(1, e.getNumIdentidad());
            cs.setString(2, e.getNombre());
            cs.setString(3, e.getApellido());
            cs.setString(4, e.getTelefono());
            cs.setString(5, e.getCorreo());
            cs.setInt(6, e.getIdTipoEmpleado());
            cs.execute();
        }
    }

    public void eliminarEmpleado(String dni) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_empleado_eliminar(?)}")) {
            cs.setString(1, dni);
            cs.execute();
        }
    }

    public void restaurarEmpleado(String dni) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_empleado_restaurar(?)}")) {
            cs.setString(1, dni);
            cs.execute();
        }
    }

    // --- Veterinarios ---
    public List<Veterinario> listarVeterinarios(boolean incluirInactivos) throws SQLException {
        List<Veterinario> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_veterinario_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Veterinario v = new Veterinario();
                    v.setIdVeterinario(rs.getInt("id_veterinario"));
                    int col = rs.getInt("codigo_colegiado");
                    v.setCodigoColegiado(rs.wasNull() ? null : col);
                    v.setEstado(rs.getInt("estado") == 1);
                    v.setNumIdentidadEmpleado(rs.getString("num_identidad_empleado"));
                    v.setNombreVeterinario(rs.getString("nombre_veterinario"));
                    v.setIdEspecialidad(rs.getInt("id_especialidad"));
                    v.setNombreEspecialidad(rs.getString("nombre_especialidad"));
                    lista.add(v);
                }
            }
        }
        return lista;
    }

    public int insertarVeterinario(Veterinario v) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_veterinario_insertar(?, ?, ?, ?)}")) {
            if (v.getCodigoColegiado() != null) cs.setInt(1, v.getCodigoColegiado());
            else cs.setNull(1, Types.INTEGER);
            cs.setString(2, v.getNumIdentidadEmpleado());
            cs.setInt(3, v.getIdEspecialidad());
            cs.registerOutParameter(4, Types.INTEGER);
            cs.execute();
            return cs.getInt(4);
        }
    }

    public void actualizarVeterinario(Veterinario v) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_veterinario_actualizar(?, ?, ?)}")) {
            cs.setInt(1, v.getIdVeterinario());
            if (v.getCodigoColegiado() != null) cs.setInt(2, v.getCodigoColegiado());
            else cs.setNull(2, Types.INTEGER);
            cs.setInt(3, v.getIdEspecialidad());
            cs.execute();
        }
    }

    public void eliminarVeterinario(int id) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_veterinario_eliminar(?)}")) {
            cs.setInt(1, id);
            cs.execute();
        }
    }

    public void restaurarVeterinario(int id) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_veterinario_restaurar(?)}")) {
            cs.setInt(1, id);
            cs.execute();
        }
    }

    // --- Usuarios ---
    public List<Usuario> listarUsuarios(boolean incluirInactivos) throws SQLException {
        List<Usuario> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_usuario_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Usuario u = new Usuario();
                    u.setIdUsuario(rs.getLong("id_usuario"));
                    u.setNombreUsuario(rs.getString("nombre_usuario"));
                    u.setActivo(rs.getInt("activo") == 1);
                    u.setNumIdentidadEmpleado(rs.getString("num_identidad_empleado"));
                    u.setNombreEmpleado(rs.getString("nombre_empleado"));
                    u.setIdRol(rs.getInt("id_rol"));
                    u.setNombreRol(rs.getString("nombre_rol"));
                    lista.add(u);
                }
            }
        }
        return lista;
    }

    public long insertarUsuario(String username, String passwordPlano, String dniEmpleado, int idRol) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_usuario_insertar(?, ?, ?, ?, ?)}")) {
            cs.setString(1, username);
            cs.setString(2, PasswordUtil.sha256(passwordPlano));
            cs.setString(3, dniEmpleado);
            cs.setInt(4, idRol);
            cs.registerOutParameter(5, Types.BIGINT);
            cs.execute();
            return cs.getLong(5);
        }
    }

    public void actualizarUsuario(long idUsuario, String username, int idRol) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_usuario_actualizar(?, ?, ?)}")) {
            cs.setLong(1, idUsuario);
            cs.setString(2, username);
            cs.setInt(3, idRol);
            cs.execute();
        }
    }

    public void eliminarUsuario(long idUsuario) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_usuario_eliminar(?)}")) {
            cs.setLong(1, idUsuario);
            cs.execute();
        }
    }

    public String cambiarContrasenaUsuario(long idUsuario, String nuevaContrasenaPlano) throws SQLException {
        String nuevoHash = PasswordUtil.sha256(nuevaContrasenaPlano);
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_usuario_cambiar_contrasena(?, ?)}")) {
            cs.setLong(1, idUsuario);
            cs.setString(2, nuevoHash);
            cs.execute();
        }
        return nuevoHash;
    }

    public void restaurarUsuario(long idUsuario) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_usuario_restaurar(?)}")) {
            cs.setLong(1, idUsuario);
            cs.execute();
        }
    }
}
