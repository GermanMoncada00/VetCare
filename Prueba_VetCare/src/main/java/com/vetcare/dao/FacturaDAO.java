package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.config.SessionManager;
import com.vetcare.model.DetalleFactura;
import com.vetcare.model.Factura;

import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

public class FacturaDAO {

    private final CierreCajaDAO cierreCajaDAO = new CierreCajaDAO();

    public int obtenerProximoId() throws SQLException {
        String sqlInfo = "SELECT GREATEST("
                + "COALESCE((SELECT MAX(id_factura) + 1 FROM factura), 1), "
                + "COALESCE((SELECT AUTO_INCREMENT FROM information_schema.TABLES "
                + "WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'factura'), 1)"
                + ") AS proximo_id";
        try (Connection conn = DatabaseConnection.getConnection()) {
            try (PreparedStatement ps = conn.prepareStatement(sqlInfo); ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getInt("proximo_id");
                }
            } catch (SQLException ignored) {
                try (PreparedStatement ps = conn.prepareStatement("SELECT COALESCE(MAX(id_factura), 0) + 1 FROM factura"); ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        return rs.getInt(1);
                    }
                }
            }
        }
        return 1;
    }

    public List<Factura> listar(boolean incluirInactivos) throws SQLException {
        List<Factura> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_factura_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Factura f = new Factura();
                    f.setIdFactura(rs.getInt("id_factura"));
                    Timestamp ts = rs.getTimestamp("fecha_emision");
                    if (ts != null) {
                        f.setFechaEmision(ts.toLocalDateTime());
                    }
                    f.setSubtotal(rs.getBigDecimal("subtotal"));
                    f.setImpuesto(rs.getBigDecimal("impuesto"));
                    f.setDescuento(rs.getBigDecimal("descuento"));
                    f.setTotal(rs.getBigDecimal("total"));
                    f.setIdCliente(rs.getString("id_cliente"));
                    f.setNombreCliente(rs.getString("nombre_cliente"));
                    int idCons = rs.getInt("id_consulta");
                    f.setIdConsulta(rs.wasNull() ? null : idCons);
                    f.setIdEstadoFactura(rs.getInt("id_estado_factura"));
                    f.setEstadoFactura(rs.getString("estado_factura"));
                    f.setIdMetodoPago(rs.getInt("id_metodo_pago"));
                    f.setMetodoPago(rs.getString("metodo_pago"));
                    if (hasColumn(rs, "id_cierre")) {
                        int idCierre = rs.getInt("id_cierre");
                        f.setIdCierre(rs.wasNull() ? null : idCierre);
                    }
                    if (hasColumn(rs, "id_usuario")) {
                        long idUsr = rs.getLong("id_usuario");
                        f.setIdUsuario(rs.wasNull() ? null : idUsr);
                    }
                    if (hasColumn(rs, "usuario_responsable")) {
                        f.setUsuarioResponsable(rs.getString("usuario_responsable"));
                    }
                    if (hasColumn(rs, "estado_caja")) {
                        f.setEstadoCaja(rs.getString("estado_caja"));
                    }
                    try {
                        f.setTipoServicio(rs.getString("tipo_servicio"));
                    } catch (SQLException ignored) {
                        f.setTipoServicio("Sin ítems");
                    }
                    f.setActivo(rs.getInt("activo") == 1);
                    lista.add(f);
                }
            }
        }
        return lista;
    }

    public int insertar(Factura f) throws SQLException {
        long idUsuario = resolverIdUsuarioResponsable(f);
        verificarCajaAbiertaUsuario(idUsuario);

        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_factura_insertar(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)}")) {
            cs.setBigDecimal(1, f.getSubtotal() != null ? f.getSubtotal() : BigDecimal.ZERO);
            cs.setBigDecimal(2, f.getImpuesto() != null ? f.getImpuesto() : BigDecimal.ZERO);
            cs.setBigDecimal(3, f.getDescuento() != null ? f.getDescuento() : BigDecimal.ZERO);
            cs.setBigDecimal(4, f.getTotal() != null ? f.getTotal() : BigDecimal.ZERO);
            cs.setString(5, f.getIdCliente());
            if (f.getIdConsulta() != null) {
                cs.setInt(6, f.getIdConsulta());
            } else {
                cs.setNull(6, Types.INTEGER);
            }
            cs.setInt(7, f.getIdEstadoFactura());
            cs.setInt(8, f.getIdMetodoPago());
            cs.setLong(9, idUsuario);
            cs.registerOutParameter(10, Types.INTEGER);
            cs.execute();
            return cs.getInt(10);
        }
    }

    public void actualizar(Factura f) throws SQLException {
        long idUsuario = resolverIdUsuarioResponsable(f);
        verificarCajaAbiertaUsuario(idUsuario);

        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_factura_actualizar(?, ?, ?, ?, ?)}")) {
            cs.setInt(1, f.getIdFactura());
            cs.setInt(2, f.getIdEstadoFactura());
            cs.setInt(3, f.getIdMetodoPago());
            if (f.getIdConsulta() != null) {
                cs.setInt(4, f.getIdConsulta());
            } else {
                cs.setNull(4, Types.INTEGER);
            }
            cs.setLong(5, idUsuario);
            cs.execute();
        }
    }

    private long resolverIdUsuarioResponsable(Factura f) throws SQLException {
        if (f != null && f.getIdUsuario() != null && f.getIdUsuario() > 0) {
            return f.getIdUsuario();
        }
        if (SessionManager.haySesionActiva()) {
            return SessionManager.getUsuarioActual().getIdUsuario();
        }
        throw new SQLException("No hay una sesión de usuario activa para registrar operaciones de facturación.");
    }

    private void verificarCajaAbiertaUsuario(long idUsuario) throws SQLException {
        if (!cierreCajaDAO.tieneCajaAbierta(idUsuario)) {
            throw new SQLException("No puedes realizar operaciones de facturación sin haber realizado la apertura de caja.");
        }
    }

    private boolean hasColumn(ResultSet rs, String colName) throws SQLException {
        ResultSetMetaData meta = rs.getMetaData();
        int count = meta.getColumnCount();
        for (int i = 1; i <= count; i++) {
            if (colName.equalsIgnoreCase(meta.getColumnLabel(i))) {
                return true;
            }
        }
        return false;
    }

    public void eliminar(int idFactura) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_factura_eliminar(?)}")) {
            cs.setInt(1, idFactura);
            cs.execute();
        }
    }

    public void restaurar(int idFactura) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_factura_restaurar(?)}")) {
            cs.setInt(1, idFactura);
            cs.execute();
        }
    }

    public List<DetalleFactura> listarDetalles(int idFactura) throws SQLException {
        List<DetalleFactura> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_detalle_factura_listar_por_factura(?, 0)}")) {
            cs.setInt(1, idFactura);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    DetalleFactura d = new DetalleFactura();
                    d.setIdDetalleFactura(rs.getInt("id_detalle_factura"));
                    d.setCantidad(rs.getBigDecimal("cantidad"));
                    d.setPrecioUnitario(rs.getBigDecimal("precio_unitario"));
                    d.setSubtotalLinea(rs.getBigDecimal("subtotal_linea"));
                    d.setDescuento(rs.getBigDecimal("descuento"));
                    d.setImpuesto(rs.getBigDecimal("impuesto"));
                    d.setTotalLinea(rs.getBigDecimal("total_linea"));
                    d.setIdTipoItem(rs.getInt("id_tipo_item"));
                    d.setTipoItemDescripcion(rs.getString("item_descripcion"));
                    int idServ = rs.getInt("id_servicio");
                    d.setIdServicio(rs.wasNull() ? null : idServ);
                    int idProd = rs.getInt("producto_id_producto");
                    d.setIdProducto(rs.wasNull() ? null : idProd);
                    d.setDescripcionItem(rs.getString("descripcion_item"));
                    d.setIdFactura(rs.getInt("id_factura"));
                    d.setActivo(rs.getInt("activo") == 1);
                    lista.add(d);
                }
            }
        }
        return lista;
    }

    public int insertarDetalle(DetalleFactura d) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_detalle_factura_insertar(?, ?, ?, ?, ?, ?, ?, ?, ?)}")) {
            cs.setBigDecimal(1, d.getCantidad());
            cs.setBigDecimal(2, d.getPrecioUnitario());
            cs.setBigDecimal(3, d.getDescuento() != null ? d.getDescuento() : BigDecimal.ZERO);
            cs.setBigDecimal(4, d.getImpuesto() != null ? d.getImpuesto() : BigDecimal.ZERO);
            cs.setInt(5, d.getIdTipoItem());
            if (d.getIdServicio() != null) {
                cs.setInt(6, d.getIdServicio());
            } else {
                cs.setNull(6, Types.INTEGER);
            }
            cs.setInt(7, d.getIdFactura());
            if (d.getIdProducto() != null) {
                cs.setInt(8, d.getIdProducto());
            } else {
                cs.setNull(8, Types.INTEGER);
            }
            cs.registerOutParameter(9, Types.INTEGER);
            cs.execute();
            return cs.getInt(9);
        }
    }

    public void eliminarDetalle(int idDetalleFactura) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_detalle_factura_eliminar(?)}")) {
            cs.setInt(1, idDetalleFactura);
            cs.execute();
        }
    }
}
