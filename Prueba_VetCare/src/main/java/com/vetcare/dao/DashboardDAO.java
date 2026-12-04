package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.ChartPoint;
import com.vetcare.model.DashboardKpi;

import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

/**
 * DAO para las tarjetas KPI y gráficos (línea y barras) del Dashboard.
 */
public class DashboardDAO {

    public DashboardKpi obtenerKpis() throws SQLException {
        DashboardKpi kpi = new DashboardKpi();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_dashboard_kpis()}");
             ResultSet rs = cs.executeQuery()) {
            if (rs.next()) {
                kpi.setIngresosTotales(rs.getBigDecimal("ingresos_totales"));
                kpi.setIngresosMesActual(rs.getBigDecimal("ingresos_mes_actual"));
                kpi.setFacturasEmitidas(rs.getInt("facturas_emitidas"));
                kpi.setCitasTotales(rs.getInt("citas_totales"));
                kpi.setCitasHoy(rs.getInt("citas_hoy"));
                kpi.setCitasPendientes(rs.getInt("citas_pendientes"));
                kpi.setPacientesActivos(rs.getInt("pacientes_activos"));
                kpi.setClientesActivos(rs.getInt("clientes_activos"));
                kpi.setProductosActivos(rs.getInt("productos_activos"));
                kpi.setProductosStockBajo(rs.getInt("productos_stock_bajo"));
            }
        }
        return kpi;
    }

    public List<ChartPoint> obtenerIngresosMensuales(int meses) throws SQLException {
        List<ChartPoint> puntos = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_dashboard_ingresos_mensuales(?)}")) {
            cs.setInt(1, meses);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    puntos.add(new ChartPoint(
                            rs.getString("etiqueta_mes"),
                            rs.getBigDecimal("total_ingresos"),
                            rs.getInt("cantidad_facturas")
                    ));
                }
            }
        }
        return puntos;
    }

    public List<ChartPoint> obtenerCitasMensuales(int meses) throws SQLException {
        List<ChartPoint> puntos = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_dashboard_citas_mensuales(?)}")) {
            cs.setInt(1, meses);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    int total = rs.getInt("total_citas");
                    puntos.add(new ChartPoint(
                            rs.getString("etiqueta_mes"),
                            BigDecimal.valueOf(total),
                            total
                    ));
                }
            }
        }
        return puntos;
    }

    public List<ChartPoint> obtenerCitasPorEstado() throws SQLException {
        List<ChartPoint> puntos = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_dashboard_citas_por_estado()}");
             ResultSet rs = cs.executeQuery()) {
            while (rs.next()) {
                int total = rs.getInt("total_citas");
                puntos.add(new ChartPoint(
                        rs.getString("nombre_estado"),
                        BigDecimal.valueOf(total),
                        total
                ));
            }
        }
        return puntos;
    }

    public List<ChartPoint> obtenerPacientesPorEspecie() throws SQLException {
        List<ChartPoint> puntos = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_dashboard_pacientes_por_especie()}");
             ResultSet rs = cs.executeQuery()) {
            while (rs.next()) {
                int total = rs.getInt("total_pacientes");
                puntos.add(new ChartPoint(
                        rs.getString("nombre_especie"),
                        BigDecimal.valueOf(total),
                        total
                ));
            }
        }
        return puntos;
    }

    public List<ChartPoint> obtenerTopServicios(int limite) throws SQLException {
        List<ChartPoint> puntos = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_dashboard_top_servicios(?)}")) {
            cs.setInt(1, limite);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    puntos.add(new ChartPoint(
                            rs.getString("nombre_servicio"),
                            rs.getBigDecimal("total_facturado"),
                            rs.getInt("cantidad_vendida")
                    ));
                }
            }
        }
        return puntos;
    }
}
