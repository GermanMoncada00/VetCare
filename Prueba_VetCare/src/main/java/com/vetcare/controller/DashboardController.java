package com.vetcare.controller;

import com.vetcare.config.SessionManager;
import com.vetcare.dao.DashboardDAO;
import com.vetcare.model.ChartPoint;
import com.vetcare.model.DashboardKpi;
import com.vetcare.model.UsuarioSesion;
import com.vetcare.util.AlertUtil;
import com.vetcare.view.DashboardView;
import javafx.scene.chart.XYChart;
import javafx.scene.control.Tooltip;

import java.text.NumberFormat;
import java.util.List;
import java.util.Locale;

public class DashboardController {

    private final DashboardView view;
    private final DashboardDAO dao = new DashboardDAO();
    private final NumberFormat currencyFmt = NumberFormat.getNumberInstance(Locale.US);

    public DashboardController(DashboardView view) {
        this.view = view;
        currencyFmt.setMinimumFractionDigits(2);
        currencyFmt.setMaximumFractionDigits(2);

        UsuarioSesion u = SessionManager.getUsuarioActual();
        if (u != null) {
            view.getLblSaludo().setText("¡Bienvenido de vuelta, " + u.getNombreCompleto() + "!");
        }

        view.getBtnRefrescar().setOnAction(e -> cargarDatos());
        view.getCmbSerieLinea().setOnAction(e -> cargarGraficoLinea());
        cargarDatos();
    }

    public void cargarDatos() {
        try {
            DashboardKpi kpi = dao.obtenerKpis();
            view.getLblIngresosValor().setText("L. " + currencyFmt.format(kpi.getIngresosTotales()));
            view.getLblIngresosSub().setText(
                    "Mes actual: L. " + currencyFmt.format(kpi.getIngresosMesActual())
                            + " · " + kpi.getFacturasEmitidas() + " facturas"
            );

            view.getLblCitasValor().setText(String.valueOf(kpi.getCitasTotales()));
            view.getLblCitasSub().setText(kpi.getCitasHoy() + " para hoy · " + kpi.getCitasPendientes() + " próximas");

            view.getLblPacientesValor().setText(String.valueOf(kpi.getPacientesActivos()));
            view.getLblPacientesSub().setText(kpi.getClientesActivos() + " clientes activos registrados");

            view.getLblProductosValor().setText(String.valueOf(kpi.getProductosActivos()));
            view.getLblProductosSub().setText(kpi.getProductosStockBajo() + " con stock bajo (<= mínimo)");

            cargarGraficoLinea();
            cargarBarra(view.getBarChartCitasEstado(), "Citas", dao.obtenerCitasPorEstado(), false);
            cargarBarra(view.getBarChartPacientesEspecie(), "Pacientes", dao.obtenerPacientesPorEspecie(), false);
            cargarBarra(view.getBarChartTopServicios(), "Ingresos (L.)", dao.obtenerTopServicios(6), true);
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar el dashboard", ex);
        }
    }

    private void cargarGraficoLinea() {
        try {
            boolean esIngresos = view.getCmbSerieLinea().getSelectionModel().getSelectedIndex() == 0;
            List<ChartPoint> puntos = esIngresos
                    ? dao.obtenerIngresosMensuales(6)
                    : dao.obtenerCitasMensuales(6);

            view.getLineChart().getYAxis().setLabel(esIngresos ? "Monto (L.)" : "Citas (#)");
            view.getLineChart().getData().clear();

            XYChart.Series<String, Number> serie = new XYChart.Series<>();
            serie.setName(esIngresos ? "Ingresos" : "Citas");
            for (ChartPoint p : puntos) {
                XYChart.Data<String, Number> data = new XYChart.Data<>(p.getEtiqueta(), p.getValor());
                serie.getData().add(data);
            }
            view.getLineChart().getData().add(serie);

            for (XYChart.Data<String, Number> data : serie.getData()) {
                if (data.getNode() != null) {
                    String tip = esIngresos
                            ? data.getXValue() + ": L. " + currencyFmt.format(data.getYValue())
                            : data.getXValue() + ": " + data.getYValue() + " citas";
                    Tooltip.install(data.getNode(), new Tooltip(tip));
                }
            }
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar la tendencia mensual", ex);
        }
    }

    private void cargarBarra(javafx.scene.chart.BarChart<String, Number> chart,
                             String serieName, List<ChartPoint> puntos, boolean moneda) {
        chart.getData().clear();
        XYChart.Series<String, Number> serie = new XYChart.Series<>();
        serie.setName(serieName);
        for (ChartPoint p : puntos) {
            serie.getData().add(new XYChart.Data<>(p.getEtiqueta(), p.getValor()));
        }
        chart.getData().add(serie);

        for (XYChart.Data<String, Number> data : serie.getData()) {
            if (data.getNode() != null) {
                String tip = moneda
                        ? data.getXValue() + ": L. " + currencyFmt.format(data.getYValue())
                        : data.getXValue() + ": " + data.getYValue();
                Tooltip.install(data.getNode(), new Tooltip(tip));
            }
        }
    }
}
