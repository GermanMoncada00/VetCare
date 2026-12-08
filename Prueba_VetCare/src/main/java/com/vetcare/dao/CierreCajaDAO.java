package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.config.SessionManager;
import com.vetcare.model.CierreCaja;
import com.vetcare.model.Factura;
import com.vetcare.model.MovimientoCaja;

import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.sql.Types;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

public class CierreCajaDAO {

    public Optional<CierreCaja> obtenerAbierto() throws SQLException {
        if (!SessionManager.haySesionActiva()) {
            return Optional.empty();
        }
        return obtenerAbierto(SessionManager.getUsuarioActual().getIdUsuario());
    }

    public Optional<CierreCaja> obtenerAbierto(long idUsuario) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_cierre_caja_obtener_abierto(?)}")) {
            cs.setLong(1, idUsuario);
            boolean hasResult = cs.execute();
            if (hasResult) {
                try (ResultSet rs = cs.getResultSet()) {
                    if (rs != null && rs.next()) {
                        return Optional.of(mapCierre(rs));
                    }
                }
            }
        }
        return Optional.empty();
    }

    public boolean tieneCajaAbierta(long idUsuario) throws SQLException {
        return obtenerAbierto(idUsuario).isPresent();
    }

    public int abrirCaja(long idUsuario, BigDecimal saldoInicial, String observaciones) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_cierre_caja_abrir(?, ?, ?, ?)}")) {
            cs.setLong(1, idUsuario);
            cs.setBigDecimal(2, saldoInicial != null ? saldoInicial : BigDecimal.ZERO);
            cs.setString(3, observaciones);
            cs.registerOutParameter(4, Types.INTEGER);
            cs.execute();
            return cs.getInt(4);
        }
    }

    public int registrarMovimiento(int idCierre, String tipo, BigDecimal monto, String motivo, long idUsuario) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_cierre_caja_registrar_movimiento(?, ?, ?, ?, ?, ?)}")) {
            cs.setInt(1, idCierre);
            cs.setString(2, tipo);
            cs.setBigDecimal(3, monto);
            cs.setString(4, motivo);
            cs.setLong(5, idUsuario);
            cs.registerOutParameter(6, Types.INTEGER);
            cs.execute();
            return cs.getInt(6);
        }
    }

    public List<MovimientoCaja> listarMovimientos(int idCierre) throws SQLException {
        List<MovimientoCaja> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_cierre_caja_listar_movimientos(?)}")) {
            cs.setInt(1, idCierre);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    MovimientoCaja m = new MovimientoCaja();
                    m.setIdMovimiento(rs.getInt("id_movimiento"));
                    m.setIdCierre(rs.getInt("id_cierre"));
                    m.setTipoMovimiento(rs.getString("tipo_movimiento"));
                    m.setMonto(rs.getBigDecimal("monto"));
                    m.setMotivo(rs.getString("motivo"));
                    Timestamp ts = rs.getTimestamp("fecha_movimiento");
                    if (ts != null) {
                        m.setFechaMovimiento(ts.toLocalDateTime());
                    }
                    m.setIdUsuario(rs.getLong("id_usuario"));
                    m.setNombreUsuario(rs.getString("nombre_usuario"));
                    lista.add(m);
                }
            }
        }
        return lista;
    }

    public void cerrarCaja(int idCierre, BigDecimal efectivoContado, String observaciones) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_cierre_caja_cerrar(?, ?, ?)}")) {
            cs.setInt(1, idCierre);
            cs.setBigDecimal(2, efectivoContado);
            cs.setString(3, observaciones);
            cs.execute();
        }
    }

    public List<CierreCaja> listarHistorial(LocalDate desde, LocalDate hasta, Long idUsuario) throws SQLException {
        List<CierreCaja> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_cierre_caja_listar(?, ?, ?)}")) {
            if (desde != null) {
                cs.setDate(1, Date.valueOf(desde));
            } else {
                cs.setNull(1, Types.DATE);
            }
            if (hasta != null) {
                cs.setDate(2, Date.valueOf(hasta));
            } else {
                cs.setNull(2, Types.DATE);
            }
            if (idUsuario != null && idUsuario > 0) {
                cs.setLong(3, idUsuario);
            } else {
                cs.setNull(3, Types.BIGINT);
            }

            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    lista.add(mapCierre(rs));
                }
            }
        }
        return lista;
    }

    public List<Factura> listarFacturasDelCierre(int idCierre) throws SQLException {
        List<Factura> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_cierre_caja_facturas_detalle(?)}")) {
            cs.setInt(1, idCierre);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Factura f = new Factura();
                    f.setIdFactura(rs.getInt("id_factura"));
                    Timestamp ts = rs.getTimestamp("fecha_emision");
                    if (ts != null) {
                        f.setFechaEmision(ts.toLocalDateTime());
                    }
                    f.setNombreCliente(rs.getString("nombre_cliente"));
                    f.setMetodoPago(rs.getString("metodo_pago"));
                    f.setEstadoFactura(rs.getString("estado_factura"));
                    f.setSubtotal(rs.getBigDecimal("subtotal"));
                    f.setImpuesto(rs.getBigDecimal("impuesto"));
                    f.setDescuento(rs.getBigDecimal("descuento"));
                    f.setTotal(rs.getBigDecimal("total"));
                    f.setTipoServicio(rs.getString("tipo_servicio"));
                    lista.add(f);
                }
            }
        }
        return lista;
    }

    public void corregirCierreAdmin(int idCierre, long idUsuarioAdmin, BigDecimal nuevoEfectivoContado, String motivo) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection(); CallableStatement cs = conn.prepareCall("{CALL sp_cierre_caja_corregir_admin(?, ?, ?, ?)}")) {
            cs.setInt(1, idCierre);
            cs.setLong(2, idUsuarioAdmin);
            cs.setBigDecimal(3, nuevoEfectivoContado);
            cs.setString(4, motivo);
            cs.execute();
        }
    }

    private CierreCaja mapCierre(ResultSet rs) throws SQLException {
        CierreCaja c = new CierreCaja();
        c.setIdCierre(rs.getInt("id_cierre"));
        Timestamp ap = rs.getTimestamp("fecha_apertura");
        if (ap != null) {
            c.setFechaApertura(ap.toLocalDateTime());
        }
        Timestamp ci = rs.getTimestamp("fecha_cierre");
        if (ci != null) {
            c.setFechaCierre(ci.toLocalDateTime());
        }
        c.setIdUsuario(rs.getLong("id_usuario"));
        c.setNombreUsuario(rs.getString("nombre_usuario"));
        c.setNombreResponsable(rs.getString("nombre_responsable"));
        c.setSaldoInicial(rs.getBigDecimal("saldo_inicial"));
        c.setTotalFacturas(rs.getInt("total_facturas"));
        c.setFacturasPagadas(rs.getInt("facturas_pagadas"));
        c.setFacturasPendientes(rs.getInt("facturas_pendientes"));
        c.setFacturasAnuladas(rs.getInt("facturas_anuladas"));
        c.setTotalIngresos(rs.getBigDecimal("total_ingresos"));
        c.setIngresosEfectivo(rs.getBigDecimal("ingresos_efectivo"));
        c.setIngresosTarjeta(rs.getBigDecimal("ingresos_tarjeta"));
        c.setIngresosTransferencia(rs.getBigDecimal("ingresos_transferencia"));
        c.setIngresosOtros(rs.getBigDecimal("ingresos_otros"));
        c.setEntradasEfectivo(rs.getBigDecimal("entradas_efectivo"));
        c.setSalidasEfectivo(rs.getBigDecimal("salidas_efectivo"));
        c.setEfectivoEsperado(rs.getBigDecimal("efectivo_esperado"));
        c.setEfectivoContado(rs.getBigDecimal("efectivo_contado"));
        c.setDiferencia(rs.getBigDecimal("diferencia"));
        c.setObservaciones(rs.getString("observaciones"));
        c.setEstadoCaja(rs.getString("estado_caja"));
        return c;
    }
}
