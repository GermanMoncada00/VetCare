package com.vetcare.view;

import com.vetcare.model.CierreCaja;
import com.vetcare.model.Usuario;
import com.vetcare.util.IconFactory;
import javafx.beans.property.SimpleIntegerProperty;
import javafx.beans.property.SimpleStringProperty;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.Button;
import javafx.scene.control.ComboBox;
import javafx.scene.control.DatePicker;
import javafx.scene.control.Label;
import javafx.scene.control.TableCell;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.VBox;

import java.math.BigDecimal;
import java.time.format.DateTimeFormatter;

public class CierreCajaView extends VBox {

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

    // Estado de caja actual
    private final Label lblEstadoActual = new Label("CAJA CERRADA");
    private final Label lblResumenTurno = new Label("No hay una caja abierta en este momento.");
    private final Label lblSaldoInicial = new Label("L. 0.00");
    private final Label lblIngresosDia = new Label("L. 0.00");
    private final Label lblDesglosePagos = new Label("Efectivo: L. 0.00 · Tarjeta: L. 0.00 · Transf.: L. 0.00 · Otros: L. 0.00");
    private final Label lblFacturasResumen = new Label("0 emitidas (0 pagadas · 0 pendientes · 0 anuladas)");
    private final Label lblMovimientosResumen = new Label("Entradas: L. 0.00 · Salidas: L. 0.00");
    private final Label lblEfectivoEsperado = new Label("L. 0.00");

    // Botones de jornada
    private final Button btnAbrirCaja;
    private final Button btnMovimiento;
    private final Button btnCerrarCaja;
    private final Button btnRefrescar;

    // Filtros e historial
    private final DatePicker dpDesde = new DatePicker();
    private final DatePicker dpHasta = new DatePicker();
    private final ComboBox<Usuario> cmbUsuarioFiltro = new ComboBox<>();
    private final Button btnFiltrar;
    private final Button btnLimpiarFiltros;
    private final Button btnVerFacturas;
    private final Button btnVerMovimientos;
    private final Button btnComprobante;
    private final Button btnCorregirAdmin;
    private final TableView<CierreCaja> tablaHistorial = new TableView<>();

    public CierreCajaView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnAbrirCaja = UiComponents.iconButton("Abrir Caja", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnMovimiento = UiComponents.iconButton("Entrada / Salida", IconFactory.MONEY, "#FFFFFF", "btn-info");
        btnCerrarCaja = UiComponents.iconButton("Cerrar Caja", IconFactory.LOCK, "#DC2626", "btn-danger");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader(
                "Cierre de Caja",
                "Control de apertura, ingresos pagados por método de pago, movimientos de efectivo y arqueo diario",
                btnAbrirCaja, btnMovimiento, btnCerrarCaja, btnRefrescar
        );

        // --- Tarjeta de estado actual / KPIs en vivo ---
        lblEstadoActual.getStyleClass().add("pill-inactive");
        lblResumenTurno.setStyle("-fx-text-fill: #334155; -fx-font-weight: 600;");
        HBox turnoHeader = new HBox(10, lblEstadoActual, lblResumenTurno);
        turnoHeader.setAlignment(Pos.CENTER_LEFT);

        lblFacturasResumen.getStyleClass().add("kpi-sub-neutral");
        lblDesglosePagos.getStyleClass().add("kpi-sub-positive");
        lblMovimientosResumen.getStyleClass().add("kpi-sub-neutral");

        VBox kpiSaldo = UiComponents.kpiCard("SALDO INICIAL", lblSaldoInicial, lblMovimientosResumen,
                IconFactory.MONEY, "#0D9488", "kpi-badge-teal");
        VBox kpiIngresos = UiComponents.kpiCard("INGRESOS PAGADOS DEL DÍA", lblIngresosDia, lblDesglosePagos,
                IconFactory.INVOICE, "#2563EB", "kpi-badge-blue");
        VBox kpiEsperado = UiComponents.kpiCard("EFECTIVO ESPERADO EN CAJA", lblEfectivoEsperado, lblFacturasResumen,
                IconFactory.INVENTORY, "#D97706", "kpi-badge-amber");

        HBox kpiRow = new HBox(14, kpiSaldo, kpiIngresos, kpiEsperado);

        VBox liveCard = new VBox(12, turnoHeader, kpiRow);
        liveCard.getStyleClass().add("card");

        // --- Historial de cierres ---
        dpDesde.setPromptText("Desde");
        dpDesde.setPrefWidth(135);
        dpHasta.setPromptText("Hasta");
        dpHasta.setPrefWidth(135);
        cmbUsuarioFiltro.setPromptText("Todos los usuarios");
        cmbUsuarioFiltro.setPrefWidth(175);

        btnFiltrar = UiComponents.iconButton("Filtrar", IconFactory.SEARCH, "#FFFFFF", "btn-primary");
        btnLimpiarFiltros = UiComponents.iconButton("Limpiar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        btnVerFacturas = UiComponents.iconButton("Ver Facturas", IconFactory.INVOICE, "#FFFFFF", "btn-info");
        btnVerMovimientos = UiComponents.iconButton("Movimientos", IconFactory.LIST, "#1E293B", "btn-secondary");
        btnComprobante = UiComponents.iconButton("Comprobante", IconFactory.TAG, "#15803D", "btn-success");
        btnCorregirAdmin = UiComponents.iconButton("Corrección Admin", IconFactory.EDIT, "#DC2626", "btn-danger");

        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);

        HBox filtrosBar = new HBox(8, dpDesde, dpHasta, cmbUsuarioFiltro, btnFiltrar, btnLimpiarFiltros);
        filtrosBar.setAlignment(Pos.CENTER_LEFT);

        HBox accionesBar = new HBox(8, new Label("Historial de Cierres"), spacer,
                btnVerFacturas, btnVerMovimientos, btnComprobante, btnCorregirAdmin);
        accionesBar.setAlignment(Pos.CENTER_LEFT);
        accionesBar.getChildren().getFirst().getStyleClass().add("section-title");

        configurarTablaHistorial();

        VBox historyCard = new VBox(12, accionesBar, filtrosBar, tablaHistorial);
        historyCard.getStyleClass().add("card");
        VBox.setVgrow(historyCard, Priority.ALWAYS);
        VBox.setVgrow(tablaHistorial, Priority.ALWAYS);

        getChildren().addAll(header, liveCard, historyCard);
    }

    private void configurarTablaHistorial() {
        tablaHistorial.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        TableColumn<CierreCaja, Number> cId = new TableColumn<>("ID");
        cId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdCierre()));
        cId.setMaxWidth(55);

        TableColumn<CierreCaja, String> cAp = new TableColumn<>("Apertura");
        cAp.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getFechaApertura() != null ? FMT.format(d.getValue().getFechaApertura()) : ""));
        cAp.setMinWidth(122);

        TableColumn<CierreCaja, String> cCi = new TableColumn<>("Cierre");
        cCi.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getFechaCierre() != null ? FMT.format(d.getValue().getFechaCierre()) : "En curso"));
        cCi.setMinWidth(122);

        TableColumn<CierreCaja, String> cUsr = new TableColumn<>("Responsable");
        cUsr.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreResponsable() + " (" + d.getValue().getNombreUsuario() + ")"));
        cUsr.setMinWidth(140);

        TableColumn<CierreCaja, String> cFac = new TableColumn<>("Facturas (P/Pe/A)");
        cFac.setCellValueFactory(d -> new SimpleStringProperty(
                d.getValue().getTotalFacturas() + " (" + d.getValue().getFacturasPagadas()
                + "/" + d.getValue().getFacturasPendientes() + "/" + d.getValue().getFacturasAnuladas() + ")"));
        cFac.setMinWidth(115);

        TableColumn<CierreCaja, String> cIng = new TableColumn<>("Ingresos");
        cIng.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getTotalIngresos()));
        cIng.setMinWidth(95);

        TableColumn<CierreCaja, String> cEsp = new TableColumn<>("Esperado");
        cEsp.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getEfectivoEsperado()));
        cEsp.setMinWidth(95);

        TableColumn<CierreCaja, String> cCont = new TableColumn<>("Contado");
        cCont.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getEfectivoContado() != null ? "L. " + d.getValue().getEfectivoContado() : "-"));
        cCont.setMinWidth(95);

        TableColumn<CierreCaja, BigDecimal> cDif = new TableColumn<>("Diferencia");
        cDif.setCellValueFactory(d -> new javafx.beans.property.SimpleObjectProperty<>(d.getValue().getDiferencia()));
        cDif.setMinWidth(100);
        cDif.setCellFactory(col -> new TableCell<>() {
            @Override
            protected void updateItem(BigDecimal dif, boolean empty) {
                super.updateItem(dif, empty);
                if (empty || dif == null) {
                    setText(empty ? null : "-");
                    setStyle("");
                } else {
                    int cmp = dif.compareTo(BigDecimal.ZERO);
                    String prefix = cmp > 0 ? "+L. " : (cmp < 0 ? "-L. " : "L. ");
                    setText(prefix + dif.abs().toPlainString());
                    if (cmp == 0) {
                        setStyle("-fx-text-fill: #15803D; -fx-font-weight: bold;");
                    } else if (cmp > 0) {
                        setStyle("-fx-text-fill: #0284C7; -fx-font-weight: bold;");
                    } else {
                        setStyle("-fx-text-fill: #DC2626; -fx-font-weight: bold;");
                    }
                }
            }
        });

        TableColumn<CierreCaja, String> cEst = new TableColumn<>("Estado");
        cEst.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getEstadoCaja()));
        cEst.setMaxWidth(100);
        cEst.setCellFactory(col -> new TableCell<>() {
            @Override
            protected void updateItem(String est, boolean empty) {
                super.updateItem(est, empty);
                if (empty || est == null) {
                    setGraphic(null);
                } else {
                    Label pill = new Label(est);
                    pill.getStyleClass().add("ABIERTA".equalsIgnoreCase(est) ? "pill-active" : "pill-warning");
                    setGraphic(pill);
                }
            }
        });

        tablaHistorial.getColumns().addAll(cId, cAp, cCi, cUsr, cFac, cIng, cEsp, cCont, cDif, cEst);
    }

    public Label getLblEstadoActual() {
        return lblEstadoActual;
    }

    public Label getLblResumenTurno() {
        return lblResumenTurno;
    }

    public Label getLblSaldoInicial() {
        return lblSaldoInicial;
    }

    public Label getLblIngresosDia() {
        return lblIngresosDia;
    }

    public Label getLblDesglosePagos() {
        return lblDesglosePagos;
    }

    public Label getLblFacturasResumen() {
        return lblFacturasResumen;
    }

    public Label getLblMovimientosResumen() {
        return lblMovimientosResumen;
    }

    public Label getLblEfectivoEsperado() {
        return lblEfectivoEsperado;
    }

    public Button getBtnAbrirCaja() {
        return btnAbrirCaja;
    }

    public Button getBtnMovimiento() {
        return btnMovimiento;
    }

    public Button getBtnCerrarCaja() {
        return btnCerrarCaja;
    }

    public Button getBtnRefrescar() {
        return btnRefrescar;
    }

    public DatePicker getDpDesde() {
        return dpDesde;
    }

    public DatePicker getDpHasta() {
        return dpHasta;
    }

    public ComboBox<Usuario> getCmbUsuarioFiltro() {
        return cmbUsuarioFiltro;
    }

    public Button getBtnFiltrar() {
        return btnFiltrar;
    }

    public Button getBtnLimpiarFiltros() {
        return btnLimpiarFiltros;
    }

    public Button getBtnVerFacturas() {
        return btnVerFacturas;
    }

    public Button getBtnVerMovimientos() {
        return btnVerMovimientos;
    }

    public Button getBtnComprobante() {
        return btnComprobante;
    }

    public Button getBtnCorregirAdmin() {
        return btnCorregirAdmin;
    }

    public TableView<CierreCaja> getTablaHistorial() {
        return tablaHistorial;
    }
}
