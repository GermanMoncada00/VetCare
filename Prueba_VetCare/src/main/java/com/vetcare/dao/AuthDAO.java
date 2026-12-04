package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.UsuarioSesion;
import com.vetcare.util.PasswordUtil;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Optional;

public class AuthDAO {

    public Optional<UsuarioSesion> autenticar(String nombreUsuario, String passwordPlano) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_usuario_autenticar(?)}")) {
            cs.setString(1, nombreUsuario);
            try (ResultSet rs = cs.executeQuery()) {
                if (rs.next()) {
                    String storedHash = rs.getString("contrasena_hash");
                    if (!PasswordUtil.verify(passwordPlano, storedHash)) {
                        return Optional.empty();
                    }
                    UsuarioSesion sesion = new UsuarioSesion();
                    sesion.setIdUsuario(rs.getLong("id_usuario"));
                    sesion.setNombreUsuario(rs.getString("nombre_usuario"));
                    sesion.setContrasenaHash(storedHash);
                    sesion.setNombreCompleto(rs.getString("nombre_completo"));
                    sesion.setCorreo(rs.getString("correo_electronico_empleado"));
                    sesion.setNumIdentidadEmpleado(rs.getString("num_identidad_empleado"));
                    sesion.setIdRol(rs.getInt("id_rol"));
                    sesion.setNombreRol(rs.getString("nombre_rol"));
                    return Optional.of(sesion);
                }
            }
        }
        return Optional.empty();
    }
}
