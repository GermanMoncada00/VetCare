package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.Cliente;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.List;

public class ClienteDAO {

    public List<Cliente> listar(boolean incluirInactivos) throws SQLException {
        List<Cliente> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cliente_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    lista.add(map(rs));
                }
            }
        }
        return lista;
    }

    public List<Cliente> buscar(String termino, boolean incluirInactivos) throws SQLException {
        List<Cliente> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cliente_buscar(?, ?)}")) {
            cs.setString(1, termino);
            cs.setInt(2, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    lista.add(map(rs));
                }
            }
        }
        return lista;
    }

    public void insertar(Cliente c) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cliente_insertar(?, ?, ?, ?, ?, ?)}")) {
            cs.setString(1, c.getNumIdentidad());
            cs.setString(2, c.getNombre());
            cs.setString(3, c.getApellidos());
            cs.setString(4, c.getTelefono());
            cs.setString(5, c.getCorreo());
            cs.setString(6, c.getDireccion());
            cs.execute();
        }
    }

    public void actualizar(Cliente c) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cliente_actualizar(?, ?, ?, ?, ?, ?)}")) {
            cs.setString(1, c.getNumIdentidad());
            cs.setString(2, c.getNombre());
            cs.setString(3, c.getApellidos());
            cs.setString(4, c.getTelefono());
            cs.setString(5, c.getCorreo());
            cs.setString(6, c.getDireccion());
            cs.execute();
        }
    }

    public void eliminar(String numIdentidad) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cliente_eliminar(?)}")) {
            cs.setString(1, numIdentidad);
            cs.execute();
        }
    }

    public void restaurar(String numIdentidad) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cliente_restaurar(?)}")) {
            cs.setString(1, numIdentidad);
            cs.execute();
        }
    }

    private Cliente map(ResultSet rs) throws SQLException {
        Cliente c = new Cliente();
        c.setNumIdentidad(rs.getString("num_identidad_cliente"));
        c.setNombre(rs.getString("nombre"));
        c.setApellidos(rs.getString("cliente_apellidos"));
        c.setTelefono(rs.getString("telefono"));
        c.setCorreo(rs.getString("correo_electronico"));
        c.setDireccion(rs.getString("direccion"));
        Timestamp ts = rs.getTimestamp("fecha_registro");
        if (ts != null) {
            c.setFechaRegistro(ts.toLocalDateTime());
        }
        c.setActivo(rs.getInt("activo") == 1);
        return c;
    }
}
