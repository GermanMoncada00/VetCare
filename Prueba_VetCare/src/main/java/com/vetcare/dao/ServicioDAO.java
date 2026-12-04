package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.Servicio;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

public class ServicioDAO {

    public List<Servicio> listar(boolean incluirInactivos) throws SQLException {
        List<Servicio> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_servicio_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Servicio s = new Servicio();
                    s.setIdServicio(rs.getInt("id_servicio"));
                    s.setNombreServicio(rs.getString("nombre_servicio"));
                    s.setDescripcion(rs.getString("descripcion"));
                    s.setPrecio(rs.getBigDecimal("precio"));
                    s.setEstado(rs.getInt("estado") == 1);
                    lista.add(s);
                }
            }
        }
        return lista;
    }

    public int insertar(Servicio s) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_servicio_insertar(?, ?, ?, ?)}")) {
            cs.setString(1, s.getNombreServicio());
            cs.setString(2, s.getDescripcion());
            cs.setBigDecimal(3, s.getPrecio());
            cs.registerOutParameter(4, Types.INTEGER);
            cs.execute();
            return cs.getInt(4);
        }
    }

    public void actualizar(Servicio s) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_servicio_actualizar(?, ?, ?, ?)}")) {
            cs.setInt(1, s.getIdServicio());
            cs.setString(2, s.getNombreServicio());
            cs.setString(3, s.getDescripcion());
            cs.setBigDecimal(4, s.getPrecio());
            cs.execute();
        }
    }

    public void eliminar(int idServicio) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_servicio_eliminar(?)}")) {
            cs.setInt(1, idServicio);
            cs.execute();
        }
    }

    public void restaurar(int idServicio) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_servicio_restaurar(?)}")) {
            cs.setInt(1, idServicio);
            cs.execute();
        }
    }
}
