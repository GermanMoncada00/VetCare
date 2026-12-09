package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.Medicamento;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.Date;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

public class MedicamentoDAO {

    public List<Medicamento> listar(boolean incluirInactivos) throws SQLException {
        List<Medicamento> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_medicamento_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Medicamento m = new Medicamento();
                    m.setIdMedicamento(rs.getInt("id_medicamento"));
                    m.setNombreMedicamento(rs.getString("nombre_medicamento"));
                    m.setPresentacion(rs.getString("presentacion"));
                    m.setDescripcion(rs.getString("descripcion"));
                    Date fFab = rs.getDate("fecha_fabricacion");
                    if (fFab != null) {
                        m.setFechaFabricacion(fFab.toLocalDate());
                    }
                    Date fVen = rs.getDate("fecha_vencimiento");
                    if (fVen != null) {
                        m.setFechaVencimiento(fVen.toLocalDate());
                    }
                    if (hasColumn(rs, "ruta_imagen")) {
                        m.setRutaImagen(rs.getString("ruta_imagen"));
                    }
                    m.setActivo(rs.getInt("activo") == 1);
                    lista.add(m);
                }
            }
        }
        return lista;
    }

    public int insertar(Medicamento m) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_medicamento_insertar(?, ?, ?, ?, ?, ?, ?)}")) {
            cs.setString(1, m.getNombreMedicamento());
            cs.setString(2, m.getPresentacion());
            cs.setString(3, m.getDescripcion());
            if (m.getFechaFabricacion() != null) {
                cs.setDate(4, Date.valueOf(m.getFechaFabricacion()));
            } else {
                cs.setNull(4, Types.DATE);
            }
            if (m.getFechaVencimiento() != null) {
                cs.setDate(5, Date.valueOf(m.getFechaVencimiento()));
            } else {
                cs.setNull(5, Types.DATE);
            }
            if (m.getRutaImagen() != null && !m.getRutaImagen().isBlank()) {
                cs.setString(6, m.getRutaImagen());
            } else {
                cs.setNull(6, Types.VARCHAR);
            }
            cs.registerOutParameter(7, Types.INTEGER);
            cs.execute();
            return cs.getInt(7);
        }
    }

    public void actualizar(Medicamento m) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_medicamento_actualizar(?, ?, ?, ?, ?, ?, ?)}")) {
            cs.setInt(1, m.getIdMedicamento());
            cs.setString(2, m.getNombreMedicamento());
            cs.setString(3, m.getPresentacion());
            cs.setString(4, m.getDescripcion());
            if (m.getFechaFabricacion() != null) {
                cs.setDate(5, Date.valueOf(m.getFechaFabricacion()));
            } else {
                cs.setNull(5, Types.DATE);
            }
            if (m.getFechaVencimiento() != null) {
                cs.setDate(6, Date.valueOf(m.getFechaVencimiento()));
            } else {
                cs.setNull(6, Types.DATE);
            }
            if (m.getRutaImagen() != null && !m.getRutaImagen().isBlank()) {
                cs.setString(7, m.getRutaImagen());
            } else {
                cs.setNull(7, Types.VARCHAR);
            }
            cs.execute();
        }
    }

    public void eliminar(int id) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_medicamento_eliminar(?)}")) {
            cs.setInt(1, id);
            cs.execute();
        }
    }

    public void restaurar(int id) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_medicamento_restaurar(?)}")) {
            cs.setInt(1, id);
            cs.execute();
        }
    }

    private boolean hasColumn(ResultSet rs, String columnName) throws SQLException {
        ResultSetMetaData meta = rs.getMetaData();
        int count = meta.getColumnCount();
        for (int i = 1; i <= count; i++) {
            if (columnName.equalsIgnoreCase(meta.getColumnLabel(i))) {
                return true;
            }
        }
        return false;
    }
}
