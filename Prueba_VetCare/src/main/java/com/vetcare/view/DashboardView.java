package com.vetcare.view;

import com.vetcare.util.IconFactory;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.chart.BarChart;
import javafx.scene.chart.CategoryAxis;
import javafx.scene.chart.LineChart;
import javafx.scene.chart.NumberAxis;
import javafx.scene.control.Button;
import javafx.scene.control.ComboBox;
import javafx.scene.control.Label;
import javafx.scene.control.ScrollPane;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.VBox;

/**
 * Vista principal del Dashboard con 4 Tarjetas KPI, Gráfico de Línea y Gráficos
 * de Barras.
 */
public class DashboardView extends ScrollPane {

    private final Label lblSaludo = new Label("¡Bienvenido de vuelta!");
    private final Label lblSubtitulo = new Label("Aquí está el estado actual de la clínica veterinaria para el día de hoy.");
    private final Button btnRefrescar;

    // KPI values & sublabels
    private final Label lblIngresosValor = new Label("L. 0.00");
    private final Label lblIngresosSub = new Label("0 facturas emitidas");

    private final Label lblCitasValor = new Label("0");
    private final Label lblCitasSub = new Label("0 hoy · 0 pendientes");

    private final Label lblPacientesValor = new Label("0");
    private final Label lblPacientesSub = new Label("0 clientes activos");

    private final Label lblProductosValor = new Label("0");
    private final Label lblProductosSub = new Label("0 con stock bajo");

    // Charts
    private final ComboBox<String> cmbSerieLinea = new ComboBox<>();
    private final LineChart<String, Number> lineChart;
    private final BarChart<String, Number> barChartCitasEstado;
    private final BarChart<String, Number> barChartPacientesEspecie;
    private final BarChart<String, Number> barChartTopServicios;

    public DashboardView() {
        setFitToWidth(true);
        setStyle("-fx-background-color: #F1F5F9; -fx-background: #F1F5F9; -fx-border-color: transparent;");

        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#FFFFFF", "btn-primary");

        // Header
        lblSaludo.getStyleClass().add("page-title");
        lblSubtitulo.getStyleClass().add("page-subtitle");
        VBox titleBox = new VBox(2, lblSaludo, lblSubtitulo);
        Region headerSpacer = new Region();
        HBox.setHgrow(headerSpacer, Priority.ALWAYS);
        HBox header = new HBox(12, titleBox, headerSpacer, btnRefrescar);
        header.setAlignment(Pos.CENTER_LEFT);

        // KPI Row (4 cards estilo Material Design)
        lblIngresosSub.getStyleClass().add("kpi-sub-positive");
        lblCitasSub.getStyleClass().add("kpi-sub-neutral");
        lblPacientesSub.getStyleClass().add("kpi-sub-neutral");
        lblProductosSub.getStyleClass().add("kpi-sub-warning");

        VBox cardIngresos = UiComponents.kpiCard(
                "INGRESOS TOTALES", lblIngresosValor, lblIngresosSub,
                IconFactory.MONEY, "#2563EB", "kpi-badge-blue");
        VBox cardCitas = UiComponents.kpiCard(
                "CITAS REGISTRADAS", lblCitasValor, lblCitasSub,
                IconFactory.CALENDAR, "#7C3AED", "kpi-badge-purple");
        VBox cardPacientes = UiComponents.kpiCard(
                "PACIENTES ACTIVOS", lblPacientesValor, lblPacientesSub,
                IconFactory.PETS, "#0D9488", "kpi-badge-teal");
        VBox cardProductos = UiComponents.kpiCard(
                "PRODUCTOS EN INVENTARIO", lblProductosValor, lblProductosSub,
                IconFactory.INVENTORY, "#D97706", "kpi-badge-amber");

        HBox kpiRow = new HBox(16, cardIngresos, cardCitas, cardPacientes, cardProductos);

        // Gráfico de Línea: Tendencia Mensual
        CategoryAxis lineX = new CategoryAxis();
        lineX.setLabel("Mes");
        NumberAxis lineY = new NumberAxis();
        lineY.setLabel("Monto (L.)");
        lineChart = new LineChart<>(lineX, lineY);
        lineChart.setLegendVisible(false);
        lineChart.setAnimated(false);
        lineChart.setPrefHeight(290);

        cmbSerieLinea.getItems().addAll("Ingresos Mensuales (L.)", "Citas Mensuales (#)");
        cmbSerieLinea.getSelectionModel().selectFirst();

        Label lblLineTitle = new Label("Tendencia Mensual");
        lblLineTitle.getStyleClass().add("section-title");
        Region lineSpacer = new Region();
        HBox.setHgrow(lineSpacer, Priority.ALWAYS);
        HBox lineHeader = new HBox(10, lblLineTitle, lineSpacer, cmbSerieLinea);
        lineHeader.setAlignment(Pos.CENTER_LEFT);

        VBox lineCard = new VBox(10, lineHeader, lineChart);
        lineCard.getStyleClass().add("card");
        HBox.setHgrow(lineCard, Priority.ALWAYS);

        // Gráfico de Barras 1: Citas por Estado
        CategoryAxis barCitasX = new CategoryAxis();
        barCitasX.setLabel("Estado");
        NumberAxis barCitasY = new NumberAxis();
        barCitasY.setLabel("Cantidad");
        barChartCitasEstado = new BarChart<>(barCitasX, barCitasY);
        barChartCitasEstado.setLegendVisible(false);
        barChartCitasEstado.setAnimated(false);
        barChartCitasEstado.setPrefHeight(290);
        barChartCitasEstado.getStyleClass().add("bar-chart-amber");

        Label lblBarCitasTitle = new Label("Citas por Estado");
        lblBarCitasTitle.getStyleClass().add("section-title");
        VBox barCitasCard = new VBox(10, lblBarCitasTitle, barChartCitasEstado);
        barCitasCard.getStyleClass().add("card");
        barCitasCard.setPrefWidth(390);
        HBox.setHgrow(barCitasCard, Priority.SOMETIMES);

        HBox chartsRow1 = new HBox(16, lineCard, barCitasCard);

        // Gráfico de Barras 2: Pacientes por Especie
        CategoryAxis barEspX = new CategoryAxis();
        barEspX.setLabel("Especie");
        NumberAxis barEspY = new NumberAxis();
        barEspY.setLabel("Pacientes");
        barChartPacientesEspecie = new BarChart<>(barEspX, barEspY);
        barChartPacientesEspecie.setLegendVisible(false);
        barChartPacientesEspecie.setAnimated(false);
        barChartPacientesEspecie.setPrefHeight(260);
        barChartPacientesEspecie.getStyleClass().add("bar-chart-teal");

        Label lblBarEspTitle = new Label("Pacientes Activos por Especie");
        lblBarEspTitle.getStyleClass().add("section-title");
        VBox barEspCard = new VBox(10, lblBarEspTitle, barChartPacientesEspecie);
        barEspCard.getStyleClass().add("card");
        HBox.setHgrow(barEspCard, Priority.ALWAYS);

        // Gráfico de Barras 3: Top Servicios Facturados
        CategoryAxis barServX = new CategoryAxis();
        barServX.setLabel("Servicio");
        NumberAxis barServY = new NumberAxis();
        barServY.setLabel("Total Facturado (L.)");
        barChartTopServicios = new BarChart<>(barServX, barServY);
        barChartTopServicios.setLegendVisible(false);
        barChartTopServicios.setAnimated(false);
        barChartTopServicios.setPrefHeight(260);

        Label lblBarServTitle = new Label("Top Servicios Más Facturados");
        lblBarServTitle.getStyleClass().add("section-title");
        VBox barServCard = new VBox(10, lblBarServTitle, barChartTopServicios);
        barServCard.getStyleClass().add("card");
        HBox.setHgrow(barServCard, Priority.ALWAYS);

        HBox chartsRow2 = new HBox(16, barEspCard, barServCard);

        VBox container = new VBox(18, header, kpiRow, chartsRow1, chartsRow2);
        container.getStyleClass().add("content-area");
        container.setPadding(new Insets(24, 28, 28, 28));
        setContent(container);
    }

    public Label getLblSaludo() {
        return lblSaludo;
    }

    public Button getBtnRefrescar() {
        return btnRefrescar;
    }

    public Label getLblIngresosValor() {
        return lblIngresosValor;
    }

    public Label getLblIngresosSub() {
        return lblIngresosSub;
    }

    public Label getLblCitasValor() {
        return lblCitasValor;
    }

    public Label getLblCitasSub() {
        return lblCitasSub;
    }

    public Label getLblPacientesValor() {
        return lblPacientesValor;
    }

    public Label getLblPacientesSub() {
        return lblPacientesSub;
    }

    public Label getLblProductosValor() {
        return lblProductosValor;
    }

    public Label getLblProductosSub() {
        return lblProductosSub;
    }

    public ComboBox<String> getCmbSerieLinea() {
        return cmbSerieLinea;
    }

    public LineChart<String, Number> getLineChart() {
        return lineChart;
    }

    public BarChart<String, Number> getBarChartCitasEstado() {
        return barChartCitasEstado;
    }

    public BarChart<String, Number> getBarChartPacientesEspecie() {
        return barChartPacientesEspecie;
    }

    public BarChart<String, Number> getBarChartTopServicios() {
        return barChartTopServicios;
    }
}
