package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.Producto;

import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

public class ProductoDAO {

    public List<Producto> listar(boolean incluirInactivos) throws SQLException {
        List<Producto> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_producto_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    lista.add(map(rs));
                }
            }
        }
        return lista;
    }

    public List<Producto> buscar(String termino, Integer idCategoria, boolean incluirInactivos) throws SQLException {
        List<Producto> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_producto_buscar(?, ?, ?)}")) {
            cs.setString(1, termino);
            if (idCategoria != null) {
                cs.setInt(2, idCategoria);
            } else {
                cs.setNull(2, Types.INTEGER);
            }
            cs.setInt(3, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    lista.add(map(rs));
                }
            }
        }
        return lista;
    }

    public int insertar(Producto p) throws SQLException {
        int idGenerado;
        try (Connection conn = DatabaseConnection.getConnection()) {
            conn.setAutoCommit(false);
            try {
                try (CallableStatement cs = conn.prepareCall("{CALL sp_producto_insertar(?, ?, ?, ?, ?, ?, ?, ?)}")) {
                    cs.setString(1, p.getNombreProducto());
                    cs.setString(2, p.getDescripcion());
                    cs.setString(3, p.getTipoMedida());
                    cs.setBigDecimal(4, p.getPrecioVenta());
                    cs.setInt(5, p.getIdProveedor());
                    cs.setInt(6, p.getIdCategoria());
                    if (p.getRutaImagen() != null && !p.getRutaImagen().isBlank()) {
                        cs.setString(7, p.getRutaImagen());
                    } else {
                        cs.setNull(7, Types.VARCHAR);
                    }
                    cs.registerOutParameter(8, Types.INTEGER);
                    cs.execute();
                    idGenerado = cs.getInt(8);
                }
                registrarStock(conn, idGenerado, p);
                conn.commit();
            } catch (SQLException | RuntimeException ex) {
                try {
                    conn.rollback();
                } catch (SQLException rollbackError) {
                    ex.addSuppressed(rollbackError);
                }
                throw ex;
            }
        }
        return idGenerado;
    }

    public void actualizar(Producto p) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection()) {
            conn.setAutoCommit(false);
            try {
                try (CallableStatement cs = conn.prepareCall("{CALL sp_producto_actualizar(?, ?, ?, ?, ?, ?, ?, ?)}")) {
                    cs.setInt(1, p.getIdProducto());
                    cs.setString(2, p.getNombreProducto());
                    cs.setString(3, p.getDescripcion());
                    cs.setString(4, p.getTipoMedida());
                    cs.setBigDecimal(5, p.getPrecioVenta());
                    cs.setInt(6, p.getIdProveedor());
                    cs.setInt(7, p.getIdCategoria());
                    if (p.getRutaImagen() != null && !p.getRutaImagen().isBlank()) {
                        cs.setString(8, p.getRutaImagen());
                    } else {
                        cs.setNull(8, Types.VARCHAR);
                    }
                    cs.execute();
                }
                registrarStock(conn, p.getIdProducto(), p);
                conn.commit();
            } catch (SQLException | RuntimeException ex) {
                try {
                    conn.rollback();
                } catch (SQLException rollbackError) {
                    ex.addSuppressed(rollbackError);
                }
                throw ex;
            }
        }
    }

    private void registrarStock(Connection conn, int idProducto, Producto p) throws SQLException {
        try (CallableStatement cs = conn.prepareCall("{CALL sp_stock_almacen_insertar(?, ?, ?, ?, ?)}")) {
            cs.setInt(1, p.getCantidadActual());
            cs.setBigDecimal(2, p.getStockMinimo() != null ? p.getStockMinimo() : BigDecimal.valueOf(5));
            cs.setBigDecimal(3, p.getStockMaximo() != null ? p.getStockMaximo() : BigDecimal.valueOf(100));
            cs.setInt(4, idProducto);
            cs.registerOutParameter(5, Types.INTEGER);
            cs.execute();
        }
    }

    public void ajustarStock(int idProducto, int delta) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_stock_almacen_ajustar(?, ?)}")) {
            cs.setInt(1, idProducto);
            cs.setInt(2, delta);
            cs.execute();
        }
    }

    public void eliminar(int idProducto) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_producto_eliminar(?)}")) {
            cs.setInt(1, idProducto);
            cs.execute();
        }
    }

    public void restaurar(int idProducto) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_producto_restaurar(?)}")) {
            cs.setInt(1, idProducto);
            cs.execute();
        }
    }

    private Producto map(ResultSet rs) throws SQLException {
        Producto p = new Producto();
        p.setIdProducto(rs.getInt("id_producto"));
        p.setNombreProducto(rs.getString("nombre_producto"));
        p.setDescripcion(rs.getString("descripcion"));
        p.setTipoMedida(rs.getString("tipo_medida"));
        p.setPrecioVenta(rs.getBigDecimal("precio_venta"));
        if (hasColumn(rs, "ruta_imagen")) {
            p.setRutaImagen(rs.getString("ruta_imagen"));
        }
        p.setEstado(rs.getInt("estado") == 1);
        p.setIdProveedor(rs.getInt("proveedor_id_proveedor"));
        p.setNombreProveedor(rs.getString("nombre_proveedor"));
        p.setIdCategoria(rs.getInt("categoria_producto_id_categoria_producto"));
        p.setNombreCategoria(rs.getString("nombre_categoria"));
        p.setCantidadActual(rs.getInt("cantidad_actual"));
        p.setStockMinimo(rs.getBigDecimal("stock_minimo"));
        if (hasColumn(rs, "stock_maximo")) {
            p.setStockMaximo(rs.getBigDecimal("stock_maximo"));
        }
        return p;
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
