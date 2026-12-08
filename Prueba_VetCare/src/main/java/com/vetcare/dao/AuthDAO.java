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
        try (Connection conn = DatabaseConnection.getConnection()) {
            UsuarioSesion sesion;
            String storedHash;
            try (CallableStatement cs = conn.prepareCall("{CALL sp_usuario_autenticar(?)}")) {
                cs.setString(1, nombreUsuario);
                try (ResultSet rs = cs.executeQuery()) {
                    if (!rs.next()) {
                        return Optional.empty();
                    }
                    storedHash = rs.getString("contrasena_hash");
                    if (!PasswordUtil.verify(passwordPlano, storedHash)) {
                        return Optional.empty();
                    }
                    sesion = new UsuarioSesion();
                    sesion.setIdUsuario(rs.getLong("id_usuario"));
                    sesion.setNombreUsuario(rs.getString("nombre_usuario"));
                    sesion.setContrasenaHash(storedHash);
                    sesion.setNombreCompleto(rs.getString("nombre_completo"));
                    sesion.setCorreo(rs.getString("correo_electronico_empleado"));
                    sesion.setNumIdentidadEmpleado(rs.getString("num_identidad_empleado"));
                    sesion.setIdRol(rs.getInt("id_rol"));
                    sesion.setNombreRol(rs.getString("nombre_rol"));
                    try {
                        int idVet = rs.getInt("id_veterinario");
                        sesion.setIdVeterinario(rs.wasNull() ? null : idVet);
                    } catch (SQLException ignored) {
                        sesion.setIdVeterinario(null);
                    }
                }
            }
            if (PasswordUtil.needsUpgrade(storedHash)) {
                String upgradedHash = PasswordUtil.hash(passwordPlano);
                try (CallableStatement upgrade = conn.prepareCall("{CALL sp_usuario_cambiar_contrasena(?, ?)}")) {
                    upgrade.setLong(1, sesion.getIdUsuario());
                    upgrade.setString(2, upgradedHash);
                    upgrade.execute();
                }
                sesion.setContrasenaHash(upgradedHash);
            }
            return Optional.of(sesion);
        }
    }
}
