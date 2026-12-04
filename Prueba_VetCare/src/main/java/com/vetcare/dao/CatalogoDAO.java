package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.CatalogoItem;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

/**
 * DAO genérico basado en CallableStatement para los 16 catálogos de mantenimiento.
 */
public class CatalogoDAO {

    public List<CatalogoItem> listar(CatalogoTipo tipo, boolean incluirInactivos) throws SQLException {
        List<CatalogoItem> lista = new ArrayList<>();
        String call = "{CALL " + tipo.spPrefix + "_listar(?)}";
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall(call)) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    lista.add(mapRow(tipo, rs));
                }
            }
        }
        return lista;
    }

    public List<CatalogoItem> listarRazasPorEspecie(int idEspecie, boolean incluirInactivos) throws SQLException {
        List<CatalogoItem> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_raza_listar_por_especie(?, ?)}")) {
            cs.setInt(1, idEspecie);
            cs.setInt(2, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    lista.add(mapRow(CatalogoTipo.RAZA, rs));
                }
            }
        }
        return lista;
    }

    public int insertar(CatalogoTipo tipo, CatalogoItem item) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection()) {
            if (tipo.tieneFk()) {
                try (CallableStatement cs = conn.prepareCall("{CALL " + tipo.spPrefix + "_insertar(?, ?, ?)}")) {
                    cs.setString(1, item.getNombre());
                    cs.setInt(2, item.getFkId());
                    cs.registerOutParameter(3, Types.INTEGER);
                    cs.execute();
                    return cs.getInt(3);
                }
            } else if (tipo.tieneBloqueaHorario) {
                try (CallableStatement cs = conn.prepareCall("{CALL " + tipo.spPrefix + "_insertar(?, ?, ?)}")) {
                    cs.setString(1, item.getNombre());
                    cs.setInt(2, Boolean.TRUE.equals(item.getFlagExtra()) ? 1 : 0);
                    cs.registerOutParameter(3, Types.INTEGER);
                    cs.execute();
                    return cs.getInt(3);
                }
            } else if (tipo.tieneDescripcion()) {
                try (CallableStatement cs = conn.prepareCall("{CALL " + tipo.spPrefix + "_insertar(?, ?, ?)}")) {
                    cs.setString(1, item.getNombre());
                    cs.setString(2, item.getDescripcion());
                    cs.registerOutParameter(3, Types.INTEGER);
                    cs.execute();
                    return cs.getInt(3);
                }
            } else {
                try (CallableStatement cs = conn.prepareCall("{CALL " + tipo.spPrefix + "_insertar(?, ?)}")) {
                    cs.setString(1, item.getNombre());
                    cs.registerOutParameter(2, Types.INTEGER);
                    cs.execute();
                    return cs.getInt(2);
                }
            }
        }
    }

    public void actualizar(CatalogoTipo tipo, CatalogoItem item) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection()) {
            if (tipo.tieneFk()) {
                try (CallableStatement cs = conn.prepareCall("{CALL " + tipo.spPrefix + "_actualizar(?, ?, ?)}")) {
                    cs.setInt(1, item.getId());
                    cs.setString(2, item.getNombre());
                    cs.setInt(3, item.getFkId());
                    cs.execute();
                }
            } else if (tipo.tieneBloqueaHorario) {
                try (CallableStatement cs = conn.prepareCall("{CALL " + tipo.spPrefix + "_actualizar(?, ?, ?)}")) {
                    cs.setInt(1, item.getId());
                    cs.setString(2, item.getNombre());
                    cs.setInt(3, Boolean.TRUE.equals(item.getFlagExtra()) ? 1 : 0);
                    cs.execute();
                }
            } else if (tipo.tieneDescripcion()) {
                try (CallableStatement cs = conn.prepareCall("{CALL " + tipo.spPrefix + "_actualizar(?, ?, ?)}")) {
                    cs.setInt(1, item.getId());
                    cs.setString(2, item.getNombre());
                    cs.setString(3, item.getDescripcion());
                    cs.execute();
                }
            } else {
                try (CallableStatement cs = conn.prepareCall("{CALL " + tipo.spPrefix + "_actualizar(?, ?)}")) {
                    cs.setInt(1, item.getId());
                    cs.setString(2, item.getNombre());
                    cs.execute();
                }
            }
        }
    }

    public void eliminar(CatalogoTipo tipo, int id) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL " + tipo.spPrefix + "_eliminar(?)}")) {
            cs.setInt(1, id);
            cs.execute();
        }
    }

    public void restaurar(CatalogoTipo tipo, int id) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL " + tipo.spPrefix + "_restaurar(?)}")) {
            cs.setInt(1, id);
            cs.execute();
        }
    }

    private CatalogoItem mapRow(CatalogoTipo tipo, ResultSet rs) throws SQLException {
        CatalogoItem item = new CatalogoItem();
        item.setId(rs.getInt(tipo.colId));
        item.setNombre(rs.getString(tipo.colNombre));
        if (tipo.tieneDescripcion()) {
            item.setDescripcion(rs.getString(tipo.colDescripcion));
        }
        if (tipo.tieneFk()) {
            item.setFkId(rs.getInt(tipo.colFkId));
            item.setFkNombre(rs.getString(tipo.colFkNombre));
        }
        if (tipo.tieneBloqueaHorario) {
            item.setFlagExtra(rs.getInt("bloquea_horario") == 1);
        }
        item.setActivo(rs.getInt(tipo.colActivo) == 1);
        return item;
    }
}
